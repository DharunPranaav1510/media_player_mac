import Foundation

/// Remembers where long videos were left off.
enum ResumeStore {
    private static let key = "resumePositions"
    private static let minDuration = 300.0

    static func position(for path: String) -> Double? {
        (UserDefaults.standard.dictionary(forKey: key) as? [String: Double])?[path]
    }

    static func save(path: String, position: Double, duration: Double) {
        guard duration >= minDuration else { return }
        var dict = (UserDefaults.standard.dictionary(forKey: key) as? [String: Double]) ?? [:]
        if position < 10 || position > duration * 0.95 { dict.removeValue(forKey: path) }
        else { dict[path] = position }
        UserDefaults.standard.set(dict, forKey: key)
    }

    static var all: [String: Double] { (UserDefaults.standard.dictionary(forKey: key) as? [String: Double]) ?? [:] }
}
