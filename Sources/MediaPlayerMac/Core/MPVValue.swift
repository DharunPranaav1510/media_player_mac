import Foundation
import CMpv

/// Swift-native mirror of `mpv_node`.
indirect enum MPVValue {
    case none
    case string(String)
    case int(Int64)
    case double(Double)
    case flag(Bool)
    case array([MPVValue])
    case map([String: MPVValue])

    var string: String? { if case .string(let s) = self { return s }; return nil }
    var double: Double? {
        switch self {
        case .double(let d): return d
        case .int(let i): return Double(i)
        default: return nil
        }
    }
    var int: Int? {
        switch self {
        case .int(let i): return Int(i)
        case .double(let d): return Int(d)
        default: return nil
        }
    }
    var bool: Bool? { if case .flag(let b) = self { return b }; return nil }
    var array: [MPVValue]? { if case .array(let a) = self { return a }; return nil }
    var map: [String: MPVValue]? { if case .map(let m) = self { return m }; return nil }

    subscript(key: String) -> MPVValue? { map?[key] }

    static func decode(node: UnsafePointer<mpv_node>) -> MPVValue {
        let n = node.pointee
        switch n.format {
        case MPV_FORMAT_STRING:
            return n.u.string.map { .string(String(cString: $0)) } ?? .none
        case MPV_FORMAT_FLAG: return .flag(n.u.flag != 0)
        case MPV_FORMAT_INT64: return .int(n.u.int64)
        case MPV_FORMAT_DOUBLE: return .double(n.u.double_)
        case MPV_FORMAT_NODE_ARRAY:
            guard let list = n.u.list else { return .array([]) }
            let l = list.pointee
            return .array((0..<Int(l.num)).map { decode(node: UnsafePointer(l.values.advanced(by: $0))) })
        case MPV_FORMAT_NODE_MAP:
            guard let list = n.u.list else { return .map([:]) }
            let l = list.pointee
            var out: [String: MPVValue] = [:]
            for i in 0..<Int(l.num) {
                guard let key = l.keys[i] else { continue }
                out[String(cString: key)] = decode(node: UnsafePointer(l.values.advanced(by: i)))
            }
            return .map(out)
        default: return .none
        }
    }
}

struct MPVTrack: Identifiable, Hashable {
    enum Kind: String { case video, audio, sub, unknown }
    let id: Int
    let kind: Kind
    let title: String
    let lang: String
    let codec: String
    let channels: Int
    let sampleRate: Int
    let width: Int
    let height: Int
    let isDefault: Bool
    let isForced: Bool
    let isExternal: Bool
    let isAlbumArt: Bool
    var selected: Bool

    init?(_ v: MPVValue) {
        guard let m = v.map, let id = m["id"]?.int else { return nil }
        self.id = id
        kind = Kind(rawValue: m["type"]?.string ?? "") ?? .unknown
        title = m["title"]?.string ?? ""
        lang = m["lang"]?.string ?? ""
        codec = m["codec"]?.string ?? ""
        channels = m["demux-channel-count"]?.int ?? 0
        sampleRate = m["demux-samplerate"]?.int ?? 0
        width = m["demux-w"]?.int ?? 0
        height = m["demux-h"]?.int ?? 0
        isDefault = m["default"]?.bool ?? false
        isForced = m["forced"]?.bool ?? false
        isExternal = m["external"]?.bool ?? false
        isAlbumArt = m["albumart"]?.bool ?? false
        selected = m["selected"]?.bool ?? false
    }

    /// `English · AC3 5.1 · Default`
    var label: String {
        var parts: [String] = []
        let language = lang.isEmpty ? "" : (Locale.current.localizedString(forLanguageCode: lang) ?? lang)
        if !language.isEmpty { parts.append(language) }
        if !title.isEmpty, title != language { parts.append(title) }
        var tech = codec.uppercased()
        if kind == .audio, channels > 0 { tech += " " + Self.layoutName(channels) }
        if kind == .video, width > 0 { tech += " \(width)×\(height)" }
        if !tech.trimmingCharacters(in: .whitespaces).isEmpty { parts.append(tech.trimmingCharacters(in: .whitespaces)) }
        if isForced { parts.append("Forced") }
        if isExternal { parts.append("External") }
        return parts.isEmpty ? "Track \(id)" : parts.joined(separator: " · ")
    }

    static func layoutName(_ ch: Int) -> String {
        switch ch {
        case 1: return "Mono"
        case 2: return "Stereo"
        case 6: return "5.1"
        case 8: return "7.1"
        default: return "\(ch)ch"
        }
    }
}

struct MPVChapter: Identifiable, Hashable {
    let id: Int
    let title: String
    let time: Double
}
