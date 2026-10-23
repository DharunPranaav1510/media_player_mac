import Foundation

enum EQ {
    static let bands: [Double] = [31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
    static let presets: [(name: String, gains: [Double])] = [
        ("Flat", [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
        ("Bass Boost", [6, 5, 4, 2, 0, 0, 0, 0, 0, 0]),
        ("Treble Boost", [0, 0, 0, 0, 0, 1, 2, 4, 5, 6]),
        ("Vocal", [-2, -2, -1, 1, 3, 3, 2, 1, 0, -1]),
        ("Rock", [4, 3, 2, 0, -1, -1, 1, 3, 4, 4]),
        ("Classical", [0, 0, 0, 0, 0, 0, -2, -3, -3, -4]),
        ("Loudness", [5, 3, 0, 0, -1, 0, 0, 1, 3, 4]),
    ]

    /// mpv `af` value (lavfi equalizer chain). Empty string clears the filter.
    static func filter(gains: [Double]) -> String {
        guard gains.contains(where: { abs($0) > 0.05 }) else { return "" }
        let parts = zip(bands, gains).filter { abs($0.1) > 0.05 }.map {
            "equalizer=f=\(Int($0.0)):t=o:w=1:g=\(String(format: "%.1f", $0.1))"
        }
        return "lavfi=[" + parts.joined(separator: ",") + "]"
    }
}
