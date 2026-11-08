import Foundation

/// CinemaLink control-plane protocol (HTTP + WebSocket JSON). Pure Foundation so it is unit-tested.
public enum CinemaLinkOp: String, Codable, Sendable {
    case play, pause, toggle, seek, seekBy
}

public struct CinemaLinkCommand: Equatable, Sendable {
    public var op: CinemaLinkOp
    public var position: Double?
    public var delta: Double?

    public init(op: CinemaLinkOp, position: Double? = nil, delta: Double? = nil) {
        self.op = op
        self.position = position
        self.delta = delta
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
        switch op {
        case .seek:
            guard let position else { return .failure(.missingField("position")) }
            return .success(CinemaLinkCommand(op: op, position: max(0, position)))
        case .seekBy:
            guard let delta else { return .failure(.missingField("delta")) }
            return .success(CinemaLinkCommand(op: op, delta: delta))
        case .play, .pause, .toggle:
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
}

public struct CinemaLinkStatus: Equatable, Sendable {
    public var paused: Bool
    public var idle: Bool
    public var position: Double
    public var duration: Double
    public var title: String
    public var artist: String?
    public var album: String?

    public init(paused: Bool, idle: Bool, position: Double, duration: Double,
                title: String, artist: String? = nil, album: String? = nil) {
        self.paused = paused
        self.idle = idle
        self.position = position
        self.duration = duration
        self.title = title
        self.artist = artist
        self.album = album
    }

    public func jsonData() throws -> Data {
        var obj: [String: Any] = [
            "type": "status",
            "paused": paused,
            "idle": idle,
            "position": position,
            "duration": duration,
            "title": title,
        ]
        if let artist { obj["artist"] = artist }
        if let album { obj["album"] = album }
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
        // Two UUIDs → 64 hex chars; truncate/pad to the requested length.
        var hex = (UUID().uuidString + UUID().uuidString)
            .replacingOccurrences(of: "-", with: "")
            .lowercased()
        while hex.count < byteCount * 2 { hex += UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased() }
        return String(hex.prefix(byteCount * 2))
    }

    public static func isValidFormat(_ token: String) -> Bool {
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 16, trimmed.count <= 128 else { return false }
        return trimmed.unicodeScalars.allSatisfy { CharacterSet(charactersIn: "0123456789abcdefABCDEF").contains($0) }
    }
}
