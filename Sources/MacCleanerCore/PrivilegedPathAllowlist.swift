import Foundation

/// Paths that may be removed with administrator privileges (must match after standardization).
public enum PrivilegedPathAllowlist: Sendable {
    public static let allowedCanonicalPrefixes: [String] = [
        "/Library/Caches/",
        "/private/var/log/",
        "/var/log/",
        "/private/tmp/",
        "/tmp/",
    ]

    public static func isAllowed(path: String) -> Bool {
        var normalized = (path as NSString).standardizingPath
        if normalized.hasPrefix("/var/") {
            normalized = "/private" + normalized
        }
        guard normalized != "/" && normalized != "" else { return false }
        return allowedCanonicalPrefixes.contains { normalized.hasPrefix($0) }
    }

    public static func isAllowed(url: URL) -> Bool {
        isAllowed(path: url.path)
    }
}
