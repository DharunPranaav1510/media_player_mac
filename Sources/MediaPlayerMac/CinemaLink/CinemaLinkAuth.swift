import Foundation
import PlayerKit

/// Persists the CinemaLink pairing token and enabled flag in UserDefaults.
enum CinemaLinkAuth {
    static let enabledKey = "cinemalinkEnabled"
    static let tokenKey = "cinemalinkPairingToken"
    static let portKey = "cinemalinkPort"
    static let defaultPort: UInt16 = 8787

    static var isEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: enabledKey) }
        set { UserDefaults.standard.set(newValue, forKey: enabledKey) }
    }

    static var port: UInt16 {
        get {
            let v = UserDefaults.standard.integer(forKey: portKey)
            return v > 0 && v < 65536 ? UInt16(v) : defaultPort
        }
        set { UserDefaults.standard.set(Int(newValue), forKey: portKey) }
    }

    /// Returns the current pairing token, creating one if missing.
    @discardableResult
    static func ensureToken() -> String {
        if let existing = UserDefaults.standard.string(forKey: tokenKey), CinemaLinkToken.isValidFormat(existing) {
            return existing
        }
        let token = CinemaLinkToken.generate()
        UserDefaults.standard.set(token, forKey: tokenKey)
        return token
    }

    static func regenerateToken() -> String {
        let token = CinemaLinkToken.generate()
        UserDefaults.standard.set(token, forKey: tokenKey)
        return token
    }

    static func tokenMatches(_ candidate: String?) -> Bool {
        guard let candidate, !candidate.isEmpty else { return false }
        return candidate == ensureToken()
    }

    /// Extracts a bearer token from an Authorization header or `token` query param.
    static func extractToken(authorization: String?, query: [String: String]) -> String? {
        if let authorization {
            let parts = authorization.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true)
            if parts.count == 2, parts[0].lowercased() == "bearer" {
                return String(parts[1]).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return query["token"]
    }
}
