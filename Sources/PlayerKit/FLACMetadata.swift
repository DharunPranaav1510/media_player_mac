import Foundation

/// Minimal FLAC metadata reader: STREAMINFO, VORBIS_COMMENT and PICTURE blocks.
public struct FLACMetadata {
    public var sampleRate = 0
    public var bitsPerSample = 0
    public var channels = 0
    public var totalSamples: UInt64 = 0
    public var comments: [String: [String]] = [:]
    public var pictureData: Data?
    public var pictureMIME: String?

    public var duration: Double { sampleRate > 0 ? Double(totalSamples) / Double(sampleRate) : 0 }

    public func first(_ key: String) -> String? { comments[key.uppercased()]?.first }

    public enum ParseError: Error { case notFLAC, truncated }

    public static func parse(url: URL) throws -> FLACMetadata {
        try parse(data: Data(contentsOf: url, options: .mappedIfSafe))
    }

    public static func parse(data: Data) throws -> FLACMetadata {
        let bytes = [UInt8](data.prefix(4))
        guard bytes == [0x66, 0x4C, 0x61, 0x43] else { throw ParseError.notFLAC }
        var meta = FLACMetadata()
        var pos = 4
        var isLast = false
        while !isLast {
            guard pos + 4 <= data.count else { throw ParseError.truncated }
            let header = data[data.startIndex + pos]
            isLast = header & 0x80 != 0
            let type = header & 0x7F
            let length = Int(be(data, pos + 1, 3))
            pos += 4
            guard pos + length <= data.count else { throw ParseError.truncated }
            let block = data.subdata(in: (data.startIndex + pos)..<(data.startIndex + pos + length))
            switch type {
            case 0: meta.readStreamInfo(block)
            case 4: meta.readVorbisComments(block)
            case 6: if meta.pictureData == nil { meta.readPicture(block) }
            default: break
            }
            pos += length
        }
        return meta
    }

    private static func be(_ d: Data, _ offset: Int, _ count: Int) -> UInt64 {
        var v: UInt64 = 0
        for i in 0..<count { v = (v << 8) | UInt64(d[d.startIndex + offset + i]) }
        return v
    }

    private static func le32(_ d: Data, _ offset: Int) -> Int {
        var v = 0
        for i in 0..<4 { v |= Int(d[d.startIndex + offset + i]) << (8 * i) }
        return v
    }

    private mutating func readStreamInfo(_ b: Data) {
        guard b.count >= 18 else { return }
        // bytes 10..17: 20 bits rate, 3 bits (channels-1), 5 bits (bps-1), 36 bits total samples
        let packed = Self.be(b, 10, 8)
        sampleRate = Int(packed >> 44)
        channels = Int((packed >> 41) & 0x7) + 1
        bitsPerSample = Int((packed >> 36) & 0x1F) + 1
        totalSamples = packed & 0xF_FFFF_FFFF
    }

    private mutating func readVorbisComments(_ b: Data) {
        var p = 0
        guard b.count >= 4 else { return }
        let vendorLen = Self.le32(b, p); p += 4 + vendorLen
        guard p + 4 <= b.count else { return }
        let count = Self.le32(b, p); p += 4
        for _ in 0..<count {
            guard p + 4 <= b.count else { return }
            let len = Self.le32(b, p); p += 4
            guard len >= 0, p + len <= b.count else { return }
            let raw = b.subdata(in: (b.startIndex + p)..<(b.startIndex + p + len))
            p += len
            guard let s = String(data: raw, encoding: .utf8), let eq = s.firstIndex(of: "=") else { continue }
            let key = s[..<eq].uppercased()
            comments[key, default: []].append(String(s[s.index(after: eq)...]))
        }
    }

    private mutating func readPicture(_ b: Data) {
        var p = 0
        func u32() -> Int? {
            guard p + 4 <= b.count else { return nil }
            defer { p += 4 }
            return Int(Self.be(b, p, 4))
        }
        guard let kind = u32(), let mimeLen = u32(), p + mimeLen <= b.count else { return }
        let mime = String(data: b.subdata(in: (b.startIndex + p)..<(b.startIndex + p + mimeLen)), encoding: .ascii)
        p += mimeLen
        guard let descLen = u32() else { return }
        p += descLen
        p += 16 // width, height, depth, colours
        guard let dataLen = u32(), p + dataLen <= b.count, dataLen > 0 else { return }
        _ = kind
        pictureMIME = mime
        pictureData = b.subdata(in: (b.startIndex + p)..<(b.startIndex + p + dataLen))
    }
}
