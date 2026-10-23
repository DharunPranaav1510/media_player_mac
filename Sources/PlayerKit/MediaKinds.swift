import Foundation

/// File-type classification shared by the scanner and the open panels.
public enum MediaKinds {
    public static let audioExtensions: Set<String> = [
        "flac", "mp3", "m4a", "aac", "alac", "wav", "aif", "aiff", "caf", "ogg", "oga", "opus",
        "wv", "ape", "tta", "mpc", "dsf", "dff", "wma", "mka", "ac3", "dts", "m4b",
    ]
    public static let videoExtensions: Set<String> = [
        "mkv", "mp4", "m4v", "mov", "avi", "webm", "ts", "m2ts", "mts", "mpg", "mpeg", "vob",
        "flv", "wmv", "ogv", "3gp", "mxf", "divx", "rmvb", "iso",
    ]
    public static let subtitleExtensions: Set<String> = [
        "srt", "ass", "ssa", "vtt", "sub", "idx", "sup", "smi", "ttml",
    ]
    public static let playlistExtensions: Set<String> = ["m3u", "m3u8", "pls", "xspf"]

    public static func isAudio(_ url: URL) -> Bool { audioExtensions.contains(url.pathExtension.lowercased()) }
    public static func isVideo(_ url: URL) -> Bool { videoExtensions.contains(url.pathExtension.lowercased()) }
    public static func isSubtitle(_ url: URL) -> Bool { subtitleExtensions.contains(url.pathExtension.lowercased()) }
    public static func isMedia(_ url: URL) -> Bool { isAudio(url) || isVideo(url) }
}
