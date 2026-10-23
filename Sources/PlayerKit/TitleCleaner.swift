import Foundation

public enum TitleCleaner {
    private static let junk: Set<String> = [
        "1080p", "720p", "2160p", "4k", "uhd", "bluray", "blu-ray", "bdrip", "brrip", "webrip", "web-dl", "webdl",
        "hdrip", "dvdrip", "x264", "x265", "h264", "h265", "hevc", "avc", "av1", "10bit", "hdr", "hdr10", "dv",
        "remux", "proper", "extended", "repack", "aac", "ac3", "dts", "dts-hd", "truehd", "atmos", "flac",
        "ddp5", "dd5", "yify", "yts", "rarbg", "amzn", "nf", "hmax", "imax",
    ]

    /// `The.Movie.2019.1080p.BluRay.x264-GRP.mkv` → `The Movie (2019)`.
    public static func clean(_ filename: String) -> String {
        var name = (filename as NSString).deletingPathExtension
        name = name.replacingOccurrences(of: "[._]", with: " ", options: .regularExpression)
        var words: [String] = []
        var year: String?
        for raw in name.split(separator: " ").map(String.init) {
            let w = raw.trimmingCharacters(in: CharacterSet(charactersIn: "()[]"))
            let lower = w.lowercased()
            if junk.contains(lower) || lower.hasPrefix("x26") { break }
            if w.count == 4, let y = Int(w), (1900...2100).contains(y), !words.isEmpty { year = w; break }
            words.append(w)
        }
        var title = words.joined(separator: " ").trimmingCharacters(in: .whitespaces)
        if title.isEmpty { title = (filename as NSString).deletingPathExtension }
        if let year { title += " (\(year))" }
        return title
    }
}
