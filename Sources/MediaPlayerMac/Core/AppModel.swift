import SwiftUI
import AppKit
import CMpv
import PlayerKit

enum SidebarSection: String, CaseIterable, Identifiable {
    case home = "Home", albums = "Albums", songs = "Songs", movies = "Videos"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .home: return "house"
        case .albums: return "square.stack"
        case .songs: return "music.note.list"
        case .movies: return "film"
        }
    }
}

struct QueueItem: Identifiable, Hashable {
    let id = UUID()
    let url: URL
    let title: String
    let artist: String?
    let album: String?
    let track: TrackInfo?
    var isVideo: Bool { track == nil && MediaKinds.isVideo(url) }
}

final class AppModel: ObservableObject {
    static let shared = AppModel()

    let mpv = MPVController()
    let clock = PlaybackClock()
    let library = LibraryStore()
    private let nowPlaying = NowPlayingCenter()
    private let sleepGuard = IdleSleepGuard()

    // Navigation
    @Published var section: SidebarSection = .home
    @Published var isVideoMode = false
    @Published var showHero = false
    @Published var showQueue = false
    @Published var searchText = ""

    // Playback state
    @Published var queue: [QueueItem] = []
    @Published var queueIndex = -1
    @Published var isPaused = true
    @Published var isIdle = true
    @Published var isBuffering = false
    @Published var volume: Double = 100
    @Published var isMuted = false
    @Published var speed: Double = 1
    @Published var tracks: [MPVTrack] = []
    @Published var chapters: [MPVChapter] = []
    @Published var currentChapter = -1
    @Published var mediaTitle = ""
    @Published var audioInfo = ""
    @Published var videoInfo = ""
    @Published var outputDevice = ""
    @Published var loopFile = false
    @Published var abLoopActive = false
    @Published var subDelay = 0.0
    @Published var audioDelay = 0.0
    @Published var errorMessage: String?
    @Published var toast: String?
    @Published var heroAccent: NSColor?
    @Published var currentArtwork: NSImage?
    @Published var lyrics: LRC?
    @Published var audioDevices: [(id: String, name: String)] = []
    @Published var eqGains: [Double] = Array(repeating: 0, count: 10)

    // OSD
    @Published var osdVisible = true
    private var osdTimer: Timer?
    private var toastTimer: Timer?

    private var resumeTimer: Timer?
    private var pendingStart: Double?
    private var currentPath: String?
    private var keyMonitor: Any?

    var currentItem: QueueItem? { queue.indices.contains(queueIndex) ? queue[queueIndex] : nil }
    var hasVideo: Bool { tracks.contains { $0.kind == .video && !$0.isAlbumArt } }
    var audioTracks: [MPVTrack] { tracks.filter { $0.kind == .audio } }
    var subtitleTracks: [MPVTrack] { tracks.filter { $0.kind == .sub } }
    var videoTracks: [MPVTrack] { tracks.filter { $0.kind == .video && !$0.isAlbumArt } }
    var selectedSubtitle: MPVTrack? { subtitleTracks.first { $0.selected } }
    var selectedAudio: MPVTrack? { audioTracks.first { $0.selected } }

    private init() {
        mpv.onEvent = { [weak self] in self?.handle($0) }
        let observed: [(String, mpv_format)] = [
            ("time-pos", MPV_FORMAT_DOUBLE), ("duration", MPV_FORMAT_DOUBLE), ("pause", MPV_FORMAT_FLAG),
            ("volume", MPV_FORMAT_DOUBLE), ("mute", MPV_FORMAT_FLAG), ("speed", MPV_FORMAT_DOUBLE),
            ("track-list", MPV_FORMAT_NODE), ("chapter-list", MPV_FORMAT_NODE), ("chapter", MPV_FORMAT_INT64),
            ("media-title", MPV_FORMAT_STRING), ("playlist-pos", MPV_FORMAT_INT64),
            ("idle-active", MPV_FORMAT_FLAG), ("paused-for-cache", MPV_FORMAT_FLAG),
            ("audio-params", MPV_FORMAT_NODE), ("video-params", MPV_FORMAT_NODE),
            ("current-ao", MPV_FORMAT_STRING), ("audio-device", MPV_FORMAT_STRING),
            ("loop-file", MPV_FORMAT_STRING), ("sub-delay", MPV_FORMAT_DOUBLE), ("audio-delay", MPV_FORMAT_DOUBLE),
            ("demuxer-cache-time", MPV_FORMAT_DOUBLE),
        ]
        for (n, f) in observed { mpv.observe(n, f) }
        mpv.startEventLoop()
        applySettings()
        nowPlaying.install(model: self)
        installKeyMonitor()
        if let saved = UserDefaults.standard.array(forKey: "eqGains") as? [Double], saved.count == 10 { eqGains = saved }
        applyEQ()
        CinemaLinkController.shared.attach(model: self)
    }

    // MARK: Event handling (main queue)

    private func handle(_ event: MPVEvent) {
        switch event {
        case .property(let name, let v): handleProperty(name, v)
        case .fileLoaded:
            if let s = pendingStart, s > 1 { mpv.command(["seek", String(s), "absolute"]) }
            pendingStart = nil
            lyrics = loadLyrics()
            refreshNowPlaying()
            updateSleepGuard()
        case .endFile(let reason, let error):
            // reason 4 = error
            if reason == 4 {
                errorMessage = "Couldn't play \(currentItem?.title ?? "this file")" + (error != 0 ? " (mpv error \(error))" : "")
            }
            updateSleepGuard()
        case .startFile, .playbackRestart:
            updateSleepGuard()
        case .shutdown:
            sleepGuard.setPlaying(false)
        }
    }

    private func handleProperty(_ name: String, _ v: MPVValue) {
        switch name {
        case "time-pos": clock.position = v.double ?? clock.position
        case "duration": clock.duration = v.double ?? 0
        case "pause":
            isPaused = v.bool ?? true
            refreshNowPlaying()
            updateSleepGuard()
        case "volume": volume = v.double ?? volume
        case "mute": isMuted = v.bool ?? false
        case "speed": speed = v.double ?? 1
        case "idle-active":
            isIdle = v.bool ?? true
            updateSleepGuard()
        case "paused-for-cache": isBuffering = v.bool ?? false
        case "media-title": mediaTitle = v.string ?? ""
        case "current-ao", "audio-device": outputDevice = mpv.readString("audio-device") ?? ""
        case "loop-file": loopFile = (v.string ?? "no") != "no"
        case "sub-delay": subDelay = v.double ?? 0
        case "audio-delay": audioDelay = v.double ?? 0
        case "demuxer-cache-time": clock.cacheAhead = v.double ?? 0
        case "chapter": currentChapter = v.int ?? -1
        case "chapter-list":
            chapters = (v.array ?? []).enumerated().map { i, c in
                MPVChapter(id: i, title: c["title"]?.string ?? "Chapter \(i + 1)", time: c["time"]?.double ?? 0)
            }
        case "track-list":
            tracks = (v.array ?? []).compactMap(MPVTrack.init)
            videoModeCheck()
        case "playlist-pos":
            let pos = v.int ?? -1
            if pos != queueIndex {
                saveResume()
                queueIndex = pos
                onItemChanged()
            }
        case "audio-params":
            if let m = v.map {
                let rate = m["samplerate"]?.int ?? 0
                let fmt = m["format"]?.string ?? ""
                let ch = m["hr-channels"]?.string ?? m["channels"]?.string ?? ""
                audioInfo = "\(Self.formatKHz(rate)) · \(Self.bitDepth(fmt)) · \(ch)"
            } else { audioInfo = "" }
        case "video-params":
            if let m = v.map, let w = m["w"]?.int, let h = m["h"]?.int {
                var s = "\(w)×\(h)"
                if let tr = m["gamma"]?.string, tr == "pq" || tr == "hlg" { s += tr == "pq" ? " · HDR10" : " · HLG" }
                if let pf = m["pixelformat"]?.string { s += " · \(pf)" }
                videoInfo = s
            } else { videoInfo = "" }
        default: break
        }
    }

    private func videoModeCheck() {
        guard !isIdle || currentItem != nil else { return }
        if hasVideo {
            if !isVideoMode {
                withAnimation(.easeInOut(duration: 0.25)) { isVideoMode = true }
                pokeOSD()
            }
        } else if isVideoMode, currentItem != nil, !tracks.isEmpty {
            withAnimation(.easeInOut(duration: 0.25)) { isVideoMode = false }
        }
    }

    private func onItemChanged() {
        guard let item = currentItem else { return }
        currentPath = item.url.path
        currentArtwork = nil; heroAccent = nil
        if let t = item.track {
            Task { @MainActor in
                currentArtwork = await ArtworkLoader.shared.image(forTrackPath: t.path, maxPixel: 900)
                heroAccent = await ArtworkLoader.shared.accent(forTrackPath: t.path)
                refreshNowPlaying()
            }
        }
        refreshNowPlaying()
    }

    private func loadLyrics() -> LRC? {
        guard let item = currentItem else { return nil }
        let lrcURL = item.url.deletingPathExtension().appendingPathExtension("lrc")
        guard let text = try? String(contentsOf: lrcURL, encoding: .utf8) else { return nil }
        let l = LRC(parsing: text)
        return l.isEmpty ? nil : l
    }

    private func refreshNowPlaying() {
        guard let item = currentItem else { nowPlaying.clear(); return }
        nowPlaying.update(title: item.title, artist: item.artist, album: item.album, duration: clock.duration,
                          position: clock.position, playing: !isPaused, artwork: currentArtwork)
    }

    // MARK: Opening / queue

    func open(urls: [URL]) {
        let media = urls.flatMap { Self.expand($0) }.filter { MediaKinds.isMedia($0) }
        guard !media.isEmpty else {
            // A lone subtitle file dropped onto a playing video is added to it.
            if let sub = urls.first(where: MediaKinds.isSubtitle), !isIdle { mpv.command(["sub-add", sub.path, "select"]) }
            return
        }
        let byPath = Dictionary(library.tracks.map { ($0.path, $0) }, uniquingKeysWith: { a, _ in a })
        let items = media.map { url -> QueueItem in
            if let t = byPath[url.path] { return Self.item(for: t) }
            let isVid = MediaKinds.isVideo(url)
            return QueueItem(url: url, title: isVid ? TitleCleaner.clean(url.lastPathComponent) : TagReader.fallbackTitle(url),
                             artist: nil, album: nil, track: nil)
        }
        play(items: items, startAt: 0)
    }

    func play(album: AlbumGroup, startAt index: Int = 0, shuffle: Bool = false) {
        var items = album.tracks.map(Self.item(for:))
        var start = index
        if shuffle { items.shuffle(); start = 0 }
        play(items: items, startAt: start)
    }

    func play(tracks: [TrackInfo], startAt index: Int) {
        play(items: tracks.map(Self.item(for:)), startAt: index)
    }

    func play(video: VideoItem) {
        play(items: [QueueItem(url: video.url, title: video.title, artist: nil, album: nil, track: nil)], startAt: 0)
    }

    static func item(for t: TrackInfo) -> QueueItem {
        QueueItem(url: t.url, title: t.title, artist: t.artist.isEmpty ? t.albumArtist : t.artist,
                  album: t.album.isEmpty ? nil : t.album, track: t)
    }

    private func play(items: [QueueItem], startAt: Int) {
        guard !items.isEmpty else { return }
        errorMessage = nil
        saveResume()
        queue = items
        queueIndex = -1
        tracks = []
        let start = min(max(startAt, 0), items.count - 1)
        // Resume long videos where they were left.
        if items.count == 1, items[0].isVideo { pendingStart = ResumeStore.position(for: items[0].url.path) } else { pendingStart = nil }
        mpv.command(["loadfile", items[start].url.path, "replace"])
        for (i, it) in items.enumerated() where i != start {
            // Items before `start` are inserted ahead of the current entry; after → appended.
            if i > start { mpv.command(["loadfile", it.url.path, "append"]) }
        }
        if start > 0 {
            // Prepend earlier items so Previous works: insert-at with index.
            for i in 0..<start { mpv.command(["loadfile", items[i].url.path, "insert-at", String(i)]) }
        }
        mpv.setProperty("pause", false)
        startResumeTimer()
    }

    func enqueue(_ items: [QueueItem], next: Bool) {
        guard !items.isEmpty else { return }
        if queue.isEmpty { play(items: items, startAt: 0); return }
        if next {
            let at = queueIndex + 1
            for (offset, it) in items.enumerated() {
                mpv.command(["loadfile", it.url.path, "insert-at", String(at + offset)])
            }
            queue.insert(contentsOf: items, at: at)
        } else {
            for it in items { mpv.command(["loadfile", it.url.path, "append"]) }
            queue.append(contentsOf: items)
        }
        flashToast(next ? "Playing next" : "Added to queue")
    }

    func jump(to index: Int) {
        guard queue.indices.contains(index) else { return }
        mpv.command(["set", "playlist-pos", String(index)])
        mpv.setProperty("pause", false)
    }

    func stop() {
        saveResume()
        mpv.command(["stop"])
        queue = []; queueIndex = -1; tracks = []; currentArtwork = nil; lyrics = nil
        clock.position = 0; clock.duration = 0
        withAnimation { isVideoMode = false; showHero = false }
        nowPlaying.clear()
        updateSleepGuard()
    }

    private static func expand(_ url: URL) -> [URL] {
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else { return [url] }
        let files = (FileManager.default.enumerator(at: url, includingPropertiesForKeys: nil,
                                                     options: [.skipsHiddenFiles])?.allObjects as? [URL]) ?? []
        return files.filter(MediaKinds.isMedia).sorted {
            $0.path.localizedStandardCompare($1.path) == .orderedAscending
        }
    }

    // MARK: Transport

    func togglePause() { mpv.command(["cycle", "pause"]) }
    func setPaused(_ p: Bool) { mpv.setProperty("pause", p) }
    func next() { mpv.command(["playlist-next", "force"]) }
    func previous() {
        // Standard player behaviour: restart the track if we're past 3 seconds.
        if clock.position > 3 || queueIndex <= 0 { seek(to: 0) } else { mpv.command(["playlist-prev", "force"]) }
    }
    func seek(to t: Double, exact: Bool = true) {
        clock.position = t
        mpv.command(["seek", String(max(0, t)), exact ? "absolute+exact" : "absolute+keyframes"])
    }
    func seek(by d: Double) {
        mpv.command(["seek", String(d), "relative+exact"])
        flashToast(d > 0 ? "+\(Int(d))s" : "\(Int(d))s")
    }
    func setVolume(_ v: Double) { mpv.setProperty("volume", max(0, min(200, v))) }
    func changeVolume(by d: Double) {
        setVolume(volume + d)
        flashToast("Volume \(Int(max(0, min(200, volume + d))))%")
    }
    func toggleMute() { mpv.command(["cycle", "mute"]) }
    func setSpeed(_ s: Double) { mpv.setProperty("speed", s); flashToast(String(format: "Speed %.2g×", s)) }
    func frameStep(back: Bool) { mpv.command([back ? "frame-back-step" : "frame-step"]) }
    func nextChapter() { mpv.command(["add", "chapter", "1"]) }
    func previousChapter() { mpv.command(["add", "chapter", "-1"]) }
    func seekToChapter(_ i: Int) { mpv.command(["set", "chapter", String(i)]) }
    func selectAudio(_ id: Int?) { mpv.setProperty("aid", id.map(String.init) ?? "no") }
    func selectSubtitle(_ id: Int?) { mpv.setProperty("sid", id.map(String.init) ?? "no") }
    func cycleSubtitle() { mpv.command(["cycle", "sub"]) ; flashToast("Subtitle track changed") }
    func cycleAudio() { mpv.command(["cycle", "audio"]); flashToast("Audio track changed") }
    func toggleLoopFile() { mpv.setProperty("loop-file", loopFile ? "no" : "inf"); flashToast(loopFile ? "Loop off" : "Loop on") }
    func cycleABLoop() { mpv.command(["ab-loop"]); abLoopActive.toggle() }
    func adjustSubDelay(_ d: Double) { mpv.command(["add", "sub-delay", String(d)]) }
    func adjustAudioDelay(_ d: Double) { mpv.command(["add", "audio-delay", String(d)]) }
    func toggleStats() { mpv.command(["script-binding", "stats/display-stats-toggle"]) }

    func screenshot() {
        let dir = FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask)[0]
        mpv.setProperty("screenshot-directory", dir.path)
        mpv.command(["screenshot", "video"])
        flashToast("Screenshot saved to Pictures")
    }

    func addSubtitleFile() {
        let p = NSOpenPanel()
        p.allowedContentTypes = []
        p.allowsMultipleSelection = false
        p.message = "Choose a subtitle file"
        if p.runModal() == .OK, let url = p.url { mpv.command(["sub-add", url.path, "select"]) }
    }

    func toggleFullscreen() { NSApp.keyWindow?.toggleFullScreen(nil) }
    func toggleAlwaysOnTop() {
        guard let w = NSApp.keyWindow else { return }
        w.level = w.level == .floating ? .normal : .floating
        flashToast(w.level == .floating ? "Always on top" : "Normal window level")
    }

    func setVideoAdjust(_ name: String, _ value: Double) { mpv.setProperty(name, value) }
    func setAspect(_ ratio: String) { mpv.setProperty("video-aspect-override", ratio) }
    func rotate(_ degrees: Double) { mpv.setProperty("video-rotate", degrees) }

    // MARK: EQ

    func setEQ(_ gains: [Double]) {
        eqGains = gains
        UserDefaults.standard.set(gains, forKey: "eqGains")
        applyEQ()
    }

    private func applyEQ() {
        let f = EQ.filter(gains: eqGains)
        mpv.command(f.isEmpty ? ["af", "clr", ""] : ["af", "set", f])
    }

    // MARK: Settings

    func applySettings() {
        let d = UserDefaults.standard
        mpv.setProperty("audio-exclusive", d.bool(forKey: "audioExclusive"))
        mpv.setProperty("coreaudio-change-physical-format", d.bool(forKey: "matchSampleRate"))
        mpv.setProperty("replaygain", d.string(forKey: "replayGain") ?? "no")
        mpv.setProperty("replaygain-preamp", d.double(forKey: "replayGainPreamp"))
        mpv.setProperty("gapless-audio", d.string(forKey: "gaplessMode") ?? "weak")
        mpv.setProperty("hwdec", d.object(forKey: "hwdec") as? Bool ?? true ? "auto-safe" : "no")
        let subSize = d.object(forKey: "subSize") as? Double ?? 55
        mpv.setProperty("sub-font-size", subSize)
        mpv.setProperty("deband", d.bool(forKey: "deband"))
        mpv.setProperty("video-sync", d.bool(forKey: "displayResample") ? "display-resample" : "audio")
        mpv.setProperty("interpolation", d.bool(forKey: "interpolation"))
        let dev = d.string(forKey: "audioDevice") ?? "auto"
        mpv.setProperty("audio-device", dev)
    }

    func refreshAudioDevices() {
        var out: [(String, String)] = [("auto", "System Default")]
        if let list = mpv.readNode("audio-device-list").array {
            for e in list {
                guard let id = e["name"]?.string, id != "auto" else { continue }
                out.append((id, e["description"]?.string ?? id))
            }
        }
        audioDevices = out.map { (id: $0.0, name: $0.1) }
    }

    // MARK: OSD / toast / resume

    func pokeOSD() {
        if !osdVisible {
            osdVisible = true
            mpv.setProperty("sub-margin-y", 90)
        }
        osdTimer?.invalidate()
        osdTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: false) { [weak self] _ in
            guard let self, self.isVideoMode, !self.isPaused else { return }
            withAnimation(.easeOut(duration: 0.3)) { self.osdVisible = false }
            self.mpv.setProperty("sub-margin-y", 22)
            NSCursor.setHiddenUntilMouseMoves(true)
        }
    }

    func flashToast(_ text: String) {
        toast = text
        toastTimer?.invalidate()
        toastTimer = Timer.scheduledTimer(withTimeInterval: 1.4, repeats: false) { [weak self] _ in
            withAnimation { self?.toast = nil }
        }
    }

    private func startResumeTimer() {
        resumeTimer?.invalidate()
        resumeTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in self?.saveResume() }
    }

    func saveResume() {
        guard let item = currentItem, item.isVideo, !isIdle else { return }
        ResumeStore.save(path: item.url.path, position: clock.position, duration: clock.duration)
    }

    func shutdown() {
        saveResume()
        sleepGuard.setPlaying(false)
        CinemaLinkController.shared.stop()
        mpv.shutdown()
    }

    /// Hold a NoDisplaySleep assertion while something is actively playing so the
    /// Mac doesn't idle into screensaver / display sleep mid-movie (HDMI included).
    private func updateSleepGuard() {
        let playing = !isIdle && !isPaused && currentItem != nil
        sleepGuard.setPlaying(playing)
    }

    // MARK: Keyboard

    private func installKeyMonitor() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            guard let self else { return event }
            if NSApp.keyWindow?.firstResponder is NSText { return event }
            if event.modifierFlags.intersection([.command, .control, .option]).isEmpty == false { return event }
            if self.handleKey(event) { return nil }
            return event
        }
    }

    private func handleKey(_ e: NSEvent) -> Bool {
        let shift = e.modifierFlags.contains(.shift)
        let hasMedia = !isIdle || currentItem != nil
        switch e.keyCode {
        case 49: guard hasMedia else { return false }; togglePause(); return true             // space
        case 123: guard hasMedia else { return false }; seek(by: shift ? -30 : -5); return true // ←
        case 124: guard hasMedia else { return false }; seek(by: shift ? 30 : 5); return true   // →
        case 126: guard hasMedia else { return false }; changeVolume(by: 5); return true        // ↑
        case 125: guard hasMedia else { return false }; changeVolume(by: -5); return true       // ↓
        case 53:                                                                                // esc
            if NSApp.keyWindow?.styleMask.contains(.fullScreen) == true { toggleFullscreen(); return true }
            if showHero { withAnimation { showHero = false }; return true }
            return false
        default: break
        }
        guard hasMedia, let ch = e.charactersIgnoringModifiers?.lowercased() else { return false }
        switch ch {
        case "f": toggleFullscreen()
        case "m": toggleMute()
        case "s": screenshot()
        case "c": cycleSubtitle()
        case "a": cycleAudio()
        case "l": toggleLoopFile()
        case "n": next()
        case "p": previous()
        case "[": setSpeed(max(0.25, speed - 0.25))
        case "]": setSpeed(min(4, speed + 0.25))
        case "\\": setSpeed(1)
        case ",": frameStep(back: true)
        case ".": frameStep(back: false)
        case "z": adjustSubDelay(-0.1); flashToast("Subtitle delay \(String(format: "%.1f", subDelay - 0.1))s")
        case "x": adjustSubDelay(0.1); flashToast("Subtitle delay \(String(format: "%.1f", subDelay + 0.1))s")
        case "i": toggleStats()
        default: return false
        }
        return true
    }

    // MARK: Formatting helpers

    static func formatKHz(_ rate: Int) -> String {
        guard rate > 0 else { return "—" }
        let k = Double(rate) / 1000
        return (k.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(k)) : String(format: "%.1f", k)) + " kHz"
    }

    static func bitDepth(_ fmt: String) -> String {
        switch fmt {
        case "s16", "s16p": return "16-bit"
        case "s24", "s24p": return "24-bit"
        case "s32", "s32p": return "32-bit"
        case "float", "floatp": return "32-bit float"
        case "double", "doublep": return "64-bit float"
        case "u8", "u8p": return "8-bit"
        default: return fmt
        }
    }
}
