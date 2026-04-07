import Foundation

public enum ScanEngine: Sendable {
    private static let progressEvery = 80

    public static func scan(
        rules: [ScanRule],
        cloudExclusions: CloudScanExclusions,
        shouldCancel: @escaping @Sendable () -> Bool,
        onProgress: @escaping @Sendable (ScanProgress) -> Void
    ) async -> [Candidate] {
        await Task.detached(priority: .userInitiated) {
            var candidates: [Candidate] = []
            var progress = ScanProgress()
            let fm = FileManager.default

            func bumpVisit() {
                progress.itemsProcessed += 1
                if progress.itemsProcessed % Self.progressEvery == 0 {
                    onProgress(progress)
                }
            }

            for rule in rules {
                if shouldCancel() { break }
                guard fm.fileExists(atPath: rule.rootURL.path) else { continue }

                let children: [URL]
                do {
                    children = try fm.contentsOfDirectory(
                        at: rule.rootURL,
                        includingPropertiesForKeys: [.isDirectoryKey],
                        options: [.skipsHiddenFiles]
                    )
                } catch {
                    continue
                }

                for child in children.sorted(by: { $0.path < $1.path }) {
                    if shouldCancel() { break }
                    if cloudExclusions.isUnderExcludedCloudRoot(url: child) {
                        progress.skippedCloudItems += 1
                        onProgress(progress)
                        continue
                    }

                    let size: Int64
                    do {
                        size = try computeAggregatedSize(
                            at: child,
                            cloudExclusions: cloudExclusions,
                            shouldCancel: shouldCancel,
                            onVisit: bumpVisit
                        )
                    } catch is CancellationError {
                        onProgress(progress)
                        return candidates
                    } catch {
                        continue
                    }

                    if size <= 0 { continue }

                    let candidate = Candidate(
                        url: child,
                        sizeBytes: size,
                        category: rule.category,
                        risk: rule.risk,
                        requiresAdmin: rule.requiresAdmin,
                        isSelected: true
                    )
                    candidates.append(candidate)
                    progress.candidatesFound += 1
                    onProgress(progress)
                }
            }

            onProgress(progress)
            return candidates
        }.value
    }

    private static func computeAggregatedSize(
        at url: URL,
        cloudExclusions: CloudScanExclusions,
        shouldCancel: () -> Bool,
        onVisit: () -> Void
    ) throws -> Int64 {
        if cloudExclusions.isUnderExcludedCloudRoot(url: url) {
            return 0
        }
        if cloudExclusions.shouldSkipUbiquitousItem(at: url) {
            return 0
        }

        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) else {
            return 0
        }

        if !isDir.boolValue {
            onVisit()
            if shouldCancel() { throw CancellationError() }
            let keys: Set<URLResourceKey> = [
                .fileSizeKey,
                .isUbiquitousItemKey,
                .ubiquitousItemDownloadingStatusKey,
            ]
            let rv = try url.resourceValues(forKeys: keys)
            if rv.isUbiquitousItem == true, rv.ubiquitousItemDownloadingStatus == .notDownloaded {
                return 0
            }
            return Int64(rv.fileSize ?? 0)
        }

        guard
            let enumerator = FileManager.default.enumerator(
                at: url,
                includingPropertiesForKeys: [
                    .isRegularFileKey,
                    .fileSizeKey,
                    .isUbiquitousItemKey,
                    .ubiquitousItemDownloadingStatusKey,
                ],
                options: [.skipsPackageDescendants],
                errorHandler: { _, _ in true }
            )
        else {
            return 0
        }

        var total: Int64 = 0
        while let item = enumerator.nextObject() as? URL {
            if shouldCancel() { throw CancellationError() }
            if cloudExclusions.isUnderExcludedCloudRoot(url: item) {
                continue
            }
            let keys: Set<URLResourceKey> = [
                .isRegularFileKey,
                .fileSizeKey,
                .isUbiquitousItemKey,
                .ubiquitousItemDownloadingStatusKey,
            ]
            guard let rv = try? item.resourceValues(forKeys: keys), rv.isRegularFile == true else {
                continue
            }
            if cloudExclusions.shouldSkipUbiquitousItem(at: item) {
                continue
            }
            if rv.isUbiquitousItem == true, rv.ubiquitousItemDownloadingStatus == .notDownloaded {
                continue
            }
            total += Int64(rv.fileSize ?? 0)
            onVisit()
        }

        return total
    }
}
