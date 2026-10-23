import Foundation
import AVFoundation
import PlayerKit

/// Library of scanned music tracks and video files, persisted as JSON in Application Support.
final class LibraryStore: ObservableObject {
    @Published private(set) var tracks: [TrackInfo] = []
    @Published private(set) var albums: [AlbumGroup] = []
    @Published private(set) var videos: [VideoItem] = []
    @Published private(set) var isScanning = false
    @Published private(set) var scanProgress = 0
    @Published var roots: [String] {
        didSet { UserDefaults.standard.set(roots, forKey: "libraryRoots") }
    }

    private struct Snapshot: Codable { var tracks: [TrackInfo]; var videos: [VideoItem] }

    private var cacheURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("MediaPlayerMac", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("library.json")
    }

    init() {
        roots = UserDefaults.standard.stringArray(forKey: "libraryRoots") ?? []
        if let data = try? Data(contentsOf: cacheURL),
           let snap = try? JSONDecoder().decode(Snapshot.self, from: data) {
            tracks = snap.tracks
            videos = snap.videos
            albums = LibraryGrouping.albums(from: tracks)
        }
    }

    func addRoot(_ url: URL) {
        guard !roots.contains(url.path) else { return }
        roots.append(url.path)
        rescan()
    }

    func removeRoot(_ path: String) {
        roots.removeAll { $0 == path }
        let prefix = path.hasSuffix("/") ? path : path + "/"
        tracks.removeAll { $0.path.hasPrefix(prefix) }
        videos.removeAll { $0.path.hasPrefix(prefix) }
        albums = LibraryGrouping.albums(from: tracks)
        persist()
    }

    func rescan() {
        guard !isScanning else { return }
        isScanning = true
        scanProgress = 0
        let roots = self.roots
        let known = Dictionary(uniqueKeysWithValues: tracks.map { ($0.path, $0) })
        Task.detached(priority: .utility) { [weak self] in
            var audioFiles: [(URL, Double, Int64)] = []
            var videoItems: [VideoItem] = []
            for root in roots {
                let rootURL = URL(fileURLWithPath: root)
                guard let en = FileManager.default.enumerator(
                    at: rootURL,
                    includingPropertiesForKeys: [.isRegularFileKey, .contentModificationDateKey, .fileSizeKey],
                    options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { continue }
                for case let url as URL in en {
                    guard let v = try? url.resourceValues(forKeys: [.isRegularFileKey, .contentModificationDateKey, .fileSizeKey]),
                          v.isRegularFile == true else { continue }
                    let mtime = v.contentModificationDate?.timeIntervalSince1970 ?? 0
                    let size = Int64(v.fileSize ?? 0)
                    if MediaKinds.isAudio(url) { audioFiles.append((url, mtime, size)) }
                    else if MediaKinds.isVideo(url) {
                        videoItems.append(VideoItem(path: url.path, title: TitleCleaner.clean(url.lastPathComponent),
                                                    mtime: mtime, size: size))
                    }
                }
            }
            var result: [TrackInfo] = []
            var done = 0
            await withTaskGroup(of: TrackInfo?.self) { group in
                var iterator = audioFiles.makeIterator()
                var inFlight = 0
                func enqueue() {
                    guard let (url, mtime, size) = iterator.next() else { return }
                    inFlight += 1
                    if let k = known[url.path], k.mtime == mtime, k.size == size {
                        group.addTask { k }
                    } else {
                        group.addTask { await TagReader.read(url: url, mtime: mtime, size: size) }
                    }
                }
                for _ in 0..<6 { enqueue() }
                while let item = await group.next() {
                    inFlight -= 1
                    if let item { result.append(item) }
                    done += 1
                    if done % 25 == 0 { let d = done; await MainActor.run { self?.scanProgress = d } }
                    enqueue()
                }
            }
            let tracks = result
            let videos = videoItems.sorted { $0.mtime > $1.mtime }
            let albums = LibraryGrouping.albums(from: tracks)
            await MainActor.run {
                guard let self else { return }
                self.tracks = tracks
                self.albums = albums
                self.videos = videos
                self.scanProgress = tracks.count
                self.isScanning = false
                self.persist()
            }
        }
    }

    private func persist() {
        let snap = Snapshot(tracks: tracks, videos: videos)
        let url = cacheURL
        DispatchQueue.global(qos: .utility).async {
            if let data = try? JSONEncoder().encode(snap) { try? data.write(to: url, options: .atomic) }
        }
    }

    func album(id: String) -> AlbumGroup? { albums.first { $0.id == id } }
}

/// Reads tags: our own FLAC parser for FLAC, AVFoundation for everything else.
enum TagReader {
    static func read(url: URL, mtime: Double, size: Int64) async -> TrackInfo {
        let ext = url.pathExtension.lowercased()
        var info = TrackInfo(path: url.path, title: fallbackTitle(url), codec: ext, mtime: mtime, size: size)
        info.trackNumber = leadingNumber(url.deletingPathExtension().lastPathComponent) ?? 0
        if ext == "flac", let m = try? FLACMetadata.parse(url: url) {
            info.sampleRate = m.sampleRate; info.bitDepth = m.bitsPerSample; info.channels = m.channels
            info.duration = m.duration
            if let t = m.first("TITLE"), !t.isEmpty { info.title = t }
            info.artist = m.first("ARTIST") ?? ""
            info.albumArtist = m.first("ALBUMARTIST") ?? m.first("ALBUM ARTIST") ?? ""
            info.album = m.first("ALBUM") ?? ""
            info.genre = m.first("GENRE") ?? ""
            if let tn = m.first("TRACKNUMBER") { info.trackNumber = parseSlashNumber(tn) ?? info.trackNumber }
            if let dn = m.first("DISCNUMBER") { info.discNumber = parseSlashNumber(dn) ?? 1 }
            if let d = m.first("DATE") ?? m.first("YEAR") { info.year = Int(d.prefix(4)) ?? 0 }
            return info
        }
        let asset = AVURLAsset(url: url)
        if let dur = try? await asset.load(.duration), dur.isNumeric { info.duration = dur.seconds }
        if let items = try? await asset.load(.commonMetadata) {
            for item in items {
                guard let key = item.commonKey?.rawValue else { continue }
                let s = try? await item.load(.stringValue)
                switch key {
                case "title": if let s, !s.isEmpty { info.title = s }
                case "artist": info.artist = s ?? ""
                case "albumName": info.album = s ?? ""
                case "type": info.genre = s ?? ""
                case "creationDate": if let s { info.year = Int(s.prefix(4)) ?? 0 }
                default: break
                }
            }
        }
        if let all = try? await asset.load(.metadata) {
            for item in all {
                guard let id = item.identifier else { continue }
                if id == .id3MetadataTrackNumber, let s = try? await item.load(.stringValue) {
                    info.trackNumber = parseSlashNumber(s) ?? info.trackNumber
                } else if id == .id3MetadataPartOfASet, let s = try? await item.load(.stringValue) {
                    info.discNumber = parseSlashNumber(s) ?? 1
                } else if id == .iTunesMetadataAlbumArtist || id == .id3MetadataBand, let s = try? await item.load(.stringValue) {
                    info.albumArtist = s
                } else if id == .iTunesMetadataTrackNumber, let d = try? await item.load(.dataValue), d.count >= 4 {
                    info.trackNumber = Int(d[2]) << 8 | Int(d[3])
                }
            }
        }
        if let track = try? await asset.loadTracks(withMediaType: .audio).first,
           let fd = try? await track.load(.formatDescriptions).first,
           let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(fd)?.pointee {
            info.sampleRate = Int(asbd.mSampleRate)
            info.channels = Int(asbd.mChannelsPerFrame)
            info.bitDepth = Int(asbd.mBitsPerChannel)
        }
        return info
    }

    static func fallbackTitle(_ url: URL) -> String {
        var name = url.deletingPathExtension().lastPathComponent
        if let r = name.range(of: #"^\d{1,3}[\s._-]+"#, options: .regularExpression) { name.removeSubrange(r) }
        return name
    }

    static func leadingNumber(_ s: String) -> Int? {
        guard let r = s.range(of: #"^\d{1,3}"#, options: .regularExpression) else { return nil }
        return Int(s[r])
    }

    static func parseSlashNumber(_ s: String) -> Int? {
        Int(s.split(separator: "/").first.map(String.init)?.trimmingCharacters(in: .whitespaces) ?? "")
    }
}
