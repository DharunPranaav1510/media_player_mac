import Foundation

public struct TrackInfo: Codable, Hashable, Identifiable {
    public var id: String { path }
    public var path: String
    public var title: String
    public var artist: String
    public var albumArtist: String
    public var album: String
    public var trackNumber: Int
    public var discNumber: Int
    public var year: Int
    public var genre: String
    public var duration: Double
    public var sampleRate: Int
    public var bitDepth: Int
    public var channels: Int
    public var codec: String
    public var mtime: Double
    public var size: Int64

    public init(path: String, title: String, artist: String = "", albumArtist: String = "", album: String = "",
                trackNumber: Int = 0, discNumber: Int = 1, year: Int = 0, genre: String = "", duration: Double = 0,
                sampleRate: Int = 0, bitDepth: Int = 0, channels: Int = 0, codec: String = "",
                mtime: Double = 0, size: Int64 = 0) {
        self.path = path; self.title = title; self.artist = artist; self.albumArtist = albumArtist
        self.album = album; self.trackNumber = trackNumber; self.discNumber = discNumber; self.year = year
        self.genre = genre; self.duration = duration; self.sampleRate = sampleRate; self.bitDepth = bitDepth
        self.channels = channels; self.codec = codec; self.mtime = mtime; self.size = size
    }

    public var url: URL { URL(fileURLWithPath: path) }

    /// `FLAC 24/96` style badge text.
    public var formatBadge: String {
        var parts = [codec.uppercased()]
        if bitDepth > 0 || sampleRate > 0 {
            let khz = Double(sampleRate) / 1000
            let rate = khz.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(khz)) : String(format: "%.1f", khz)
            parts.append(bitDepth > 0 ? "\(bitDepth)/\(rate)" : "\(rate) kHz")
        }
        return parts.filter { !$0.isEmpty }.joined(separator: " ")
    }
    public var isHiRes: Bool { bitDepth > 16 || sampleRate > 48_000 }
}

public struct VideoItem: Codable, Hashable, Identifiable {
    public var id: String { path }
    public var path: String
    public var title: String
    public var mtime: Double
    public var size: Int64
    public init(path: String, title: String, mtime: Double, size: Int64) {
        self.path = path; self.title = title; self.mtime = mtime; self.size = size
    }
    public var url: URL { URL(fileURLWithPath: path) }
    public var ext: String { url.pathExtension.uppercased() }
}

public struct AlbumGroup: Hashable, Identifiable {
    public let id: String
    public let title: String
    public let artist: String
    public let year: Int
    public let tracks: [TrackInfo]
    public var duration: Double { tracks.reduce(0) { $0 + $1.duration } }
    public var newestMTime: Double { tracks.map(\.mtime).max() ?? 0 }
    public var isHiRes: Bool { tracks.contains { $0.isHiRes } }
    public var codecSummary: String { Set(tracks.map { $0.codec.uppercased() }).sorted().joined(separator: ", ") }
}

public enum LibraryGrouping {
    public static func albums(from tracks: [TrackInfo]) -> [AlbumGroup] {
        var buckets: [String: [TrackInfo]] = [:]
        for t in tracks {
            let dir = (t.path as NSString).deletingLastPathComponent
            let albumKey = t.album.isEmpty ? "Unknown Album" : t.album
            // Albums are grouped by tags (album + artist), not by folder; disc subfolders merge naturally.
            let key = albumKey.lowercased() + "|" + (t.albumArtist.isEmpty ? t.artist : t.albumArtist).lowercased()
                + "|" + (discFolderParent(dir))
            buckets[key, default: []].append(t)
        }
        return buckets.map { key, items in
            let sorted = items.sorted {
                ($0.discNumber, $0.trackNumber, $0.title) < ($1.discNumber, $1.trackNumber, $1.title)
            }
            let first = sorted[0]
            let artist = !first.albumArtist.isEmpty ? first.albumArtist
                : (Set(sorted.map(\.artist)).count > 1 ? "Various Artists" : first.artist)
            return AlbumGroup(id: key, title: first.album.isEmpty ? "Unknown Album" : first.album,
                              artist: artist.isEmpty ? "Unknown Artist" : artist,
                              year: sorted.map(\.year).filter { $0 > 0 }.min() ?? 0, tracks: sorted)
        }
        .sorted { ($0.artist.lowercased(), $0.year, $0.title.lowercased()) < ($1.artist.lowercased(), $1.year, $1.title.lowercased()) }
    }

    /// Multi-disc albums often live in `Album/CD1`, `Album/CD2`; group them by the parent.
    static func discFolderParent(_ dir: String) -> String {
        let name = (dir as NSString).lastPathComponent.lowercased()
        let isDisc = name.range(of: #"^(cd|disc|disk)\s*\d+$"#, options: .regularExpression) != nil
        return isDisc ? (dir as NSString).deletingLastPathComponent : ""
    }
}
