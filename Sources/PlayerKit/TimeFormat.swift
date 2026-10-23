import Foundation

public enum TimeFormat {
    /// `1:02:03` or `2:03`. Negative and non-finite input renders as `0:00`.
    public static func clock(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds > 0 else { return "0:00" }
        let total = Int(seconds.rounded(.down))
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
    }

    /// Human duration for lists: `1 hr 42 min`, `42 min`, `3:58`.
    public static func summary(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds > 0 else { return "" }
        let total = Int(seconds)
        if total >= 3600 { return "\(total / 3600) hr \((total % 3600) / 60) min" }
        if total >= 600 { return "\(total / 60) min" }
        return clock(seconds)
    }
}
