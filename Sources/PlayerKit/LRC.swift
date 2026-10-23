import Foundation

/// Synced-lyrics (LRC) parser.
public struct LRC: Equatable {
    public struct Line: Equatable { public let time: Double; public let text: String }
    public let lines: [Line]
    public var isEmpty: Bool { lines.isEmpty }

    public init(lines: [Line]) { self.lines = lines }

    public init(parsing text: String) {
        var out: [Line] = []
        var offset = 0.0
        let stampRegex = try! NSRegularExpression(pattern: #"\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]"#)
        for rawLine in text.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.lowercased().hasPrefix("[offset:"), let close = line.firstIndex(of: "]") {
                let v = line[line.index(line.startIndex, offsetBy: 8)..<close]
                offset = (Double(v.trimmingCharacters(in: .whitespaces)) ?? 0) / 1000
                continue
            }
            let ns = line as NSString
            let matches = stampRegex.matches(in: line, range: NSRange(location: 0, length: ns.length))
            guard !matches.isEmpty else { continue }
            let textStart = matches.last!.range.location + matches.last!.range.length
            let body = ns.substring(from: textStart).trimmingCharacters(in: .whitespaces)
            for m in matches {
                let mins = Double(ns.substring(with: m.range(at: 1))) ?? 0
                let secs = Double(ns.substring(with: m.range(at: 2))) ?? 0
                var frac = 0.0
                if m.range(at: 3).location != NSNotFound {
                    let f = ns.substring(with: m.range(at: 3))
                    frac = (Double(f) ?? 0) / pow(10, Double(f.count))
                }
                out.append(Line(time: mins * 60 + secs + frac + offset, text: body))
            }
        }
        lines = out.sorted { $0.time < $1.time }
    }

    /// Index of the line that is current at `time`, or nil before the first line.
    public func activeIndex(at time: Double) -> Int? {
        guard !lines.isEmpty, time >= lines[0].time else { return nil }
        var lo = 0, hi = lines.count - 1
        while lo < hi {
            let mid = (lo + hi + 1) / 2
            if lines[mid].time <= time { lo = mid } else { hi = mid - 1 }
        }
        return lo
    }
}
