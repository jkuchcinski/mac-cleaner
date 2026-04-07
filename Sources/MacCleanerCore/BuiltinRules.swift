import Foundation

public enum BuiltinRules: Sendable {
    public enum Preset: String, CaseIterable, Identifiable, Hashable, Sendable {
        case userCaches = "Cache użytkownika (~/Library/Caches)"
        case userLogs = "Logi użytkownika (~/Library/Logs)"
        case xcodeDerivedData = "Xcode DerivedData"
        case xcodeArchives = "Xcode Archives"
        case coreSimulatorCaches = "CoreSimulator Caches"
        case userTmp = "Katalog tymczasowy użytkownika (var/folders/…/T)"
        case systemCaches = "Cache systemowy (/Library/Caches) — wymaga admina"
        case systemLogs = "Logi systemowe (/private/var/log) — wymaga admina"

        public var id: String { rawValue }
    }

    private static func home() -> URL {
        FileManager.default.homeDirectoryForCurrentUser
    }

    public static func rule(for preset: Preset) -> ScanRule? {
        let h = home()
        switch preset {
        case .userCaches:
            return ScanRule(
                rootURL: h.appendingPathComponent("Library/Caches", isDirectory: true),
                category: preset.rawValue,
                risk: 2,
                requiresAdmin: false
            )
        case .userLogs:
            return ScanRule(
                rootURL: h.appendingPathComponent("Library/Logs", isDirectory: true),
                category: preset.rawValue,
                risk: 1,
                requiresAdmin: false
            )
        case .xcodeDerivedData:
            return ScanRule(
                rootURL: h.appendingPathComponent("Library/Developer/Xcode/DerivedData", isDirectory: true),
                category: preset.rawValue,
                risk: 2,
                requiresAdmin: false
            )
        case .xcodeArchives:
            return ScanRule(
                rootURL: h.appendingPathComponent("Library/Developer/Xcode/Archives", isDirectory: true),
                category: preset.rawValue,
                risk: 3,
                requiresAdmin: false
            )
        case .coreSimulatorCaches:
            return ScanRule(
                rootURL: h.appendingPathComponent("Library/Developer/CoreSimulator/Caches", isDirectory: true),
                category: preset.rawValue,
                risk: 2,
                requiresAdmin: false
            )
        case .userTmp:
            if let tmp = userTemporaryDirectory() {
                return ScanRule(
                    rootURL: tmp,
                    category: preset.rawValue,
                    risk: 3,
                    requiresAdmin: false
                )
            }
            return nil
        case .systemCaches:
            return ScanRule(
                rootURL: URL(fileURLWithPath: "/Library/Caches", isDirectory: true),
                category: preset.rawValue,
                risk: 4,
                requiresAdmin: true
            )
        case .systemLogs:
            return ScanRule(
                rootURL: URL(fileURLWithPath: "/private/var/log", isDirectory: true),
                category: preset.rawValue,
                risk: 4,
                requiresAdmin: true
            )
        }
    }

    /// Best-effort: `getconf DARWIN_USER_TEMP_DIR` or first `NSTemporaryDirectory`-style path under var/folders.
    private static func userTemporaryDirectory() -> URL? {
        let env = ProcessInfo.processInfo.environment["TMPDIR"]
        if let env, !env.isEmpty {
            let u = URL(fileURLWithPath: env, isDirectory: true)
            if FileManager.default.fileExists(atPath: u.path) { return u }
        }
        let tmp = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        if FileManager.default.fileExists(atPath: tmp.path) { return tmp }
        return nil
    }

    public static func rules(for enabled: Set<Preset>) -> [ScanRule] {
        enabled.compactMap { rule(for: $0) }
    }
}
