import Foundation

public struct CloudScanExclusions: Sendable {
    public var skipCloudRoots: Bool

    public init(skipCloudRoots: Bool = true) {
        self.skipCloudRoots = skipCloudRoots
    }

    private static func homeDirectory() -> URL {
        FileManager.default.homeDirectoryForCurrentUser
    }

    /// Canonical excluded roots under home (for tests and documentation).
    public static func excludedRootsUnderHome() -> [String] {
        let home = (homeDirectory().path as NSString).standardizingPath
        return [
            "\(home)/Library/Mobile Documents",
            "\(home)/OneDrive",
            "\(home)/Dropbox",
            "\(home)/Google Drive",
        ]
    }

    public func isUnderExcludedCloudRoot(url: URL) -> Bool {
        guard skipCloudRoots else { return false }
        let path = (url.path as NSString).standardizingPath
        let home = (Self.homeDirectory().path as NSString).standardizingPath

        for root in Self.excludedRootsUnderHome() {
            let r = (root as NSString).standardizingPath
            if path == r || path.hasPrefix(r + "/") { return true }
        }

        if path.hasPrefix("\(home)/OneDrive - ") || path == "\(home)/OneDrive - " {
            return true
        }

        return false
    }

    public func shouldSkipUbiquitousItem(at url: URL) -> Bool {
        guard skipCloudRoots else { return false }
        let keys: Set<URLResourceKey> = [.isUbiquitousItemKey, .ubiquitousItemDownloadingStatusKey]
        guard let values = try? url.resourceValues(forKeys: keys) else { return false }
        guard values.isUbiquitousItem == true else { return false }
        if let status = values.ubiquitousItemDownloadingStatus, status == .notDownloaded {
            return true
        }
        return false
    }
}
