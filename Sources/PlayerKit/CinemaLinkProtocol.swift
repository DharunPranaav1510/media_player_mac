import Foundation

/// CinemaLink control-plane protocol (HTTP + WebSocket JSON). Pure Foundation so it is unit-tested.
public enum CinemaLinkOp: String, Codable, Sendable {
    case play, pause, toggle, seek, seekBy
    case volume, volumeBy, mute
    case speed
    case next, previous, stop
    case fullscreen
    case selectAudio, selectSubtitle, cycleAudio, cycleSubtitle
    case subDelayBy, audioDelayBy
}

public struct CinemaLinkCommand: Equatable, Sendable {
    public var op: CinemaLinkOp
    public var position: Double?
    public var delta: Double?
    public var value: Double?
    /// Track id for audio/subtitle selection; `nil` with select* means “off” when `clearTrack` is true.
    public var trackId: Int?
    public var clearTrack: Bool

    public init(op: CinemaLinkOp, position: Double? = nil, delta: Double? = nil,
                value: Double? = nil, trackId: Int? = nil, clearTrack: Bool = false) {
        self.op = op
        self.position = position
        self.delta = delta
        self.value = value
        self.trackId = trackId
        self.clearTrack = clearTrack
    }

    public static func parse(json data: Data) -> Result<CinemaLinkCommand, CinemaLinkProtocolError> {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return .failure(.invalidJSON)
        }
        guard let opRaw = obj["op"] as? String, let op = CinemaLinkOp(rawValue: opRaw) else {
            return .failure(.unknownOp)
        }
        let position = Self.number(obj["position"])
        let delta = Self.number(obj["delta"])
        let value = Self.number(obj["value"])
        let trackId = Self.int(obj["trackId"])
        let hasTrackKey = obj.keys.contains("trackId")
        let clearTrack = hasTrackKey && obj["trackId"] is NSNull

        switch op {
        case .seek:
            guard let position else { return .failure(.missingField("position")) }
            return .success(CinemaLinkCommand(op: op, position: max(0, position)))
        case .seekBy, .volumeBy, .subDelayBy, .audioDelayBy:
            guard let delta else { return .failure(.missingField("delta")) }
            return .success(CinemaLinkCommand(op: op, delta: delta))
        case .volume, .speed:
            guard let value else { return .failure(.missingField("value")) }
            return .success(CinemaLinkCommand(op: op, value: value))
        case .selectAudio, .selectSubtitle:
            if clearTrack {
                return .success(CinemaLinkCommand(op: op, clearTrack: true))
            }
            guard let trackId else { return .failure(.missingField("trackId")) }
            return .success(CinemaLinkCommand(op: op, trackId: trackId))
        case .play, .pause, .toggle, .mute, .next, .previous, .stop, .fullscreen,
             .cycleAudio, .cycleSubtitle:
            return .success(CinemaLinkCommand(op: op))
        }
    }

    private static func number(_ value: Any?) -> Double? {
        switch value {
        case let d as Double: return d
        case let i as Int: return Double(i)
        case let n as NSNumber: return n.doubleValue
        case let s as String: return Double(s)
        default: return nil
        }
    }

    private static func int(_ value: Any?) -> Int? {
        switch value {
        case let i as Int: return i
        case let n as NSNumber: return n.intValue
        case let d as Double: return Int(d)
        case let s as String: return Int(s)
        default: return nil
        }
    }
}

public struct CinemaLinkTrackInfo: Equatable, Sendable {
    public var id: Int
    public var title: String
    public var lang: String
    public var selected: Bool

    public init(id: Int, title: String, lang: String, selected: Bool) {
        self.id = id
        self.title = title
        self.lang = lang
        self.selected = selected
    }

    public func asDictionary() -> [String: Any] {
        [
            "id": id,
            "title": title,
            "lang": lang,
            "selected": selected,
        ]
    }
}

public struct CinemaLinkStatus: Equatable, Sendable {
    public var paused: Bool
    public var idle: Bool
    public var position: Double
    public var duration: Double
    public var title: String
    public var artist: String?
    public var album: String?
    public var volume: Double
    public var muted: Bool
    public var speed: Double
    public var hasVideo: Bool
    public var audioInfo: String
    public var videoInfo: String
    public var subDelay: Double
    public var audioDelay: Double
    public var audioTracks: [CinemaLinkTrackInfo]
    public var subtitleTracks: [CinemaLinkTrackInfo]

    public init(paused: Bool, idle: Bool, position: Double, duration: Double,
                title: String, artist: String? = nil, album: String? = nil,
                volume: Double = 100, muted: Bool = false, speed: Double = 1,
                hasVideo: Bool = false, audioInfo: String = "", videoInfo: String = "",
                subDelay: Double = 0, audioDelay: Double = 0,
                audioTracks: [CinemaLinkTrackInfo] = [],
                subtitleTracks: [CinemaLinkTrackInfo] = []) {
        self.paused = paused
        self.idle = idle
        self.position = position
        self.duration = duration
        self.title = title
        self.artist = artist
        self.album = album
        self.volume = volume
        self.muted = muted
        self.speed = speed
        self.hasVideo = hasVideo
        self.audioInfo = audioInfo
        self.videoInfo = videoInfo
        self.subDelay = subDelay
        self.audioDelay = audioDelay
        self.audioTracks = audioTracks
        self.subtitleTracks = subtitleTracks
    }

    public func jsonData() throws -> Data {
        var obj: [String: Any] = [
            "type": "status",
            "paused": paused,
            "idle": idle,
            "position": position,
            "duration": duration,
            "title": title,
            "volume": volume,
            "muted": muted,
            "speed": speed,
            "hasVideo": hasVideo,
            "audioInfo": audioInfo,
            "videoInfo": videoInfo,
            "subDelay": subDelay,
            "audioDelay": audioDelay,
            "audioTracks": audioTracks.map { $0.asDictionary() },
            "subtitleTracks": subtitleTracks.map { $0.asDictionary() },
        ]
        if let artist { obj["artist"] = artist }
        if let album { obj["album"] = album }
        if let aid = audioTracks.first(where: \.selected)?.id { obj["selectedAudioId"] = aid }
        if let sid = subtitleTracks.first(where: \.selected)?.id {
            obj["selectedSubtitleId"] = sid
        } else {
            obj["selectedSubtitleId"] = NSNull()
        }
        return try JSONSerialization.data(withJSONObject: obj)
    }
}

public enum CinemaLinkProtocolError: Error, Equatable, Sendable {
    case invalidJSON
    case unknownOp
    case missingField(String)
}

/// Pairing / access token helpers (hex-ish strings from UUIDs; fine for LAN pairing).
public enum CinemaLinkToken {
    public static func generate(byteCount: Int = 16) -> String {
        var hex = (UUID().uuidString + UUID().uuidString)
            .replacingOccurrences(of: "-", with: "")
            .lowercased()
        while hex.count < byteCount * 2 {
            hex += UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
        }
        return String(hex.prefix(byteCount * 2))
    }

    public static func isValidFormat(_ token: String) -> Bool {
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 16, trimmed.count <= 128 else { return false }
        return trimmed.unicodeScalars.allSatisfy {
            CharacterSet(charactersIn: "0123456789abcdefABCDEF").contains($0)
        }
    }
}
