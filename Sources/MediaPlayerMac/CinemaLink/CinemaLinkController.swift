import Foundation
import Combine
import PlayerKit

/// Owns the CinemaLink LAN server and bridges commands/status to `AppModel`.
final class CinemaLinkController: ObservableObject {
    static let shared = CinemaLinkController()

    private let server = CinemaLinkServer()
    private var cancellables = Set<AnyCancellable>()
    private let statusLock = NSLock()
    private var cachedStatus = CinemaLinkStatus(paused: true, idle: true, position: 0, duration: 0, title: "")

    @Published private(set) var isRunning = false
    @Published private(set) var lastError: String?
    @Published private(set) var lanURLs: [String] = []
    @Published private(set) var pairingToken: String = ""
    /// Last command successfully dispatched to AppModel (smoke / diagnostics).
    private(set) var lastAppliedOp: CinemaLinkOp?

    private weak var model: AppModel?

    private init() {
        pairingToken = CinemaLinkAuth.ensureToken()
    }

    func attach(model: AppModel) {
        self.model = model
        pairingToken = CinemaLinkAuth.ensureToken()
        server.onCommand = { [weak self] cmd in self?.apply(cmd) }
        server.statusProvider = { [weak self] in
            guard let self else {
                return CinemaLinkStatus(paused: true, idle: true, position: 0, duration: 0, title: "")
            }
            self.statusLock.lock()
            defer { self.statusLock.unlock() }
            return self.cachedStatus
        }

        Timer.publish(every: 0.25, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self, self.isRunning else { return }
                self.refreshStatusSnapshot()
            }
            .store(in: &cancellables)

        refreshStatusSnapshot()
        if CinemaLinkAuth.isEnabled {
            start()
        }
    }

    func start() {
        CinemaLinkAuth.isEnabled = true
        pairingToken = CinemaLinkAuth.ensureToken()
        do {
            try server.start(port: CinemaLinkAuth.port)
            isRunning = true
            lastError = nil
            lanURLs = server.lanURLs
            refreshStatusSnapshot()
            server.broadcastStatus()
        } catch {
            isRunning = false
            lastError = error.localizedDescription
            lanURLs = []
        }
    }

    func stop(disable: Bool = false) {
        if disable { CinemaLinkAuth.isEnabled = false }
        server.stop()
        isRunning = false
        lanURLs = []
    }

    func regenerateToken() {
        pairingToken = CinemaLinkAuth.regenerateToken()
        if isRunning { start() }
    }

    func refreshFromDefaults() {
        pairingToken = CinemaLinkAuth.ensureToken()
        lanURLs = isRunning ? server.lanURLs : []
    }

    private func refreshStatusSnapshot() {
        guard let model else { return }
        let item = model.currentItem
        let audio = model.audioTracks.map {
            CinemaLinkTrackInfo(
                id: $0.id,
                title: Self.trackLabel($0),
                lang: $0.lang,
                selected: $0.selected
            )
        }
        let subs = model.subtitleTracks.map {
            CinemaLinkTrackInfo(
                id: $0.id,
                title: Self.trackLabel($0),
                lang: $0.lang,
                selected: $0.selected
            )
        }
        let snap = CinemaLinkStatus(
            paused: model.isPaused,
            idle: model.isIdle,
            position: model.clock.position,
            duration: model.clock.duration,
            title: {
                if let t = item?.title, !t.isEmpty { return t }
                return model.mediaTitle
            }(),
            artist: item?.artist,
            album: item?.album,
            volume: model.volume,
            muted: model.isMuted,
            speed: model.speed,
            hasVideo: model.hasVideo,
            audioInfo: model.audioInfo,
            videoInfo: model.videoInfo,
            subDelay: model.subDelay,
            audioDelay: model.audioDelay,
            audioTracks: audio,
            subtitleTracks: subs
        )
        statusLock.lock()
        cachedStatus = snap
        statusLock.unlock()
    }

    private static func trackLabel(_ t: MPVTrack) -> String {
        var parts: [String] = []
        if !t.title.isEmpty { parts.append(t.title) }
        if !t.lang.isEmpty { parts.append(t.lang.uppercased()) }
        if parts.isEmpty { parts.append("Track \(t.id)") }
        if t.kind == .audio, t.channels > 0 { parts.append("\(t.channels)ch") }
        if t.isExternal { parts.append("ext") }
        return parts.joined(separator: " · ")
    }

    private func apply(_ cmd: CinemaLinkCommand) {
        guard let model else { return }
        switch cmd.op {
        case .play: model.setPaused(false)
        case .pause: model.setPaused(true)
        case .toggle: model.togglePause()
        case .seek:
            if let position = cmd.position { model.seek(to: position) }
        case .seekBy:
            if let delta = cmd.delta { model.seek(by: delta) }
        case .volume:
            if let value = cmd.value { model.setVolume(value) }
        case .volumeBy:
            if let delta = cmd.delta { model.changeVolume(by: delta) }
        case .mute:
            model.toggleMute()
        case .speed:
            if let value = cmd.value {
                model.setSpeed(max(0.25, min(4, value)))
            }
        case .next: model.next()
        case .previous: model.previous()
        case .stop: model.stop()
        case .fullscreen: model.toggleFullscreen()
        case .selectAudio:
            model.selectAudio(cmd.clearTrack ? nil : cmd.trackId)
        case .selectSubtitle:
            model.selectSubtitle(cmd.clearTrack ? nil : cmd.trackId)
        case .cycleAudio: model.cycleAudio()
        case .cycleSubtitle: model.cycleSubtitle()
        case .subDelayBy:
            if let delta = cmd.delta { model.adjustSubDelay(delta) }
        case .audioDelayBy:
            if let delta = cmd.delta { model.adjustAudioDelay(delta) }
        }
        lastAppliedOp = cmd.op
        refreshStatusSnapshot()
        server.broadcastStatus()
    }
}
