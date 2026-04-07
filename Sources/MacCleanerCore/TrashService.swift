import Foundation

public enum TrashServiceError: Error, LocalizedError, Sendable {
    case finderAndManualFailed(finderStderr: String, manualFailures: [String])

    public var errorDescription: String? {
        switch self {
        case let .finderAndManualFailed(finder, manual):
            var s =
                "Nie udało się opróżnić Kosza przez Findera. Upewnij się, że w Ustawieniach → Prywatność → Automatyzacja Mac Cleaner ma dostęp do Findera (lub spróbuj opróżnić Kosz ręcznie z Findera).\n\n"
            if !finder.isEmpty {
                s += "Finder/AppleScript: \(finder)\n\n"
            }
            if !manual.isEmpty {
                let sample = manual.prefix(5).joined(separator: "\n")
                s += "Próba ręczna (fragment): \(sample)"
                if manual.count > 5 {
                    s += "\n… i \(manual.count - 5) więcej."
                }
            }
            return s
        }
    }
}

public enum TrashService: Sendable {
    public static func trashRootURLs() -> [URL] {
        var urls: [URL] = []
        let fm = FileManager.default

        if let u = try? fm.url(
            for: .trashDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: false
        ) {
            urls.append(u.standardizedFileURL)
        }

        let homeTrash = fm.homeDirectoryForCurrentUser.appendingPathComponent(".Trash", isDirectory: true)
            .standardizedFileURL
        if fm.fileExists(atPath: homeTrash.path),
           !urls.contains(where: { $0.path == homeTrash.path }) {
            urls.append(homeTrash)
        }

        let volumes = URL(fileURLWithPath: "/Volumes", isDirectory: true)
        guard let contents = try? fm.contentsOfDirectory(
            at: volumes,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return urls
        }

        let uid = getuid()
        for volume in contents {
            let trash = volume.appendingPathComponent(".Trashes/\(uid)", isDirectory: true).standardizedFileURL
            if fm.fileExists(atPath: trash.path),
               !urls.contains(where: { $0.path == trash.path }) {
                urls.append(trash)
            }
        }

        return urls
    }

    public static func estimateTrashSizeBytes() async -> Int64 {
        await Task.detached(priority: .utility) {
            var total: Int64 = 0
            for root in trashRootURLs() {
                total += (try? directorySize(at: root)) ?? 0
            }
            return total
        }.value
    }

    /// Opróżnia Kosz: najpierw **Finder (AppleScript)** — tak jak system; przy niepowodzeniu próba **FileManager** (best effort).
    public static func emptyTrash() async throws -> Int64 {
        let before = await estimateTrashSizeBytes()

        let finderResult = await runFinderEmptyTrash()
        let finderOK = finderResult.ok
        let finderStderr = finderResult.stderr

        if !finderOK {
            let manualFailures = await emptyTrashFileManagerBestEffort()
            let after = await estimateTrashSizeBytes()
            let delta = max(0, before - after)
            if delta == 0, before > 0 {
                throw TrashServiceError.finderAndManualFailed(
                    finderStderr: finderStderr.trimmingCharacters(in: .whitespacesAndNewlines),
                    manualFailures: manualFailures
                )
            }
            return delta
        }

        let after = await estimateTrashSizeBytes()
        return max(0, before - after)
    }

    // MARK: - Finder (AppleScript)

    private static func runFinderEmptyTrash() async -> (ok: Bool, stderr: String) {
        await Task.detached(priority: .userInitiated) {
            let script = """
            tell application "Finder"
                try
                    set warns before emptying of trash to false
                end try
                empty trash
                try
                    set warns before emptying of trash to true
                end try
            end tell
            """

            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            p.arguments = ["-e", script]
            let errPipe = Pipe()
            p.standardError = errPipe
            p.standardOutput = Pipe()

            do {
                try p.run()
            } catch {
                return (false, error.localizedDescription)
            }
            p.waitUntilExit()

            let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
            var stderr = String(data: errData, encoding: .utf8) ?? ""

            if p.terminationStatus != 0 {
                let simple = runFinderEmptyTrashSimple()
                stderr = simple.stderr.isEmpty ? stderr : simple.stderr
                return (simple.ok, stderr)
            }
            return (true, stderr)
        }.value
    }

    private static func runFinderEmptyTrashSimple() -> (ok: Bool, stderr: String) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        p.arguments = ["-e", "tell application \"Finder\" to empty trash"]
        let errPipe = Pipe()
        p.standardError = errPipe
        p.standardOutput = Pipe()
        do {
            try p.run()
        } catch {
            return (false, error.localizedDescription)
        }
        p.waitUntilExit()
        let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
        let stderr = String(data: errData, encoding: .utf8) ?? ""
        return (p.terminationStatus == 0, stderr)
    }

    // MARK: - Ręczne usuwanie (zapasowe)

    private static func emptyTrashFileManagerBestEffort() async -> [String] {
        await Task.detached(priority: .userInitiated) {
            var failures: [String] = []
            let fm = FileManager.default
            for root in trashRootURLs() {
                let children: [URL]
                do {
                    children = try fm.contentsOfDirectory(
                        at: root,
                        includingPropertiesForKeys: nil,
                        options: []
                    )
                } catch {
                    failures.append("\(root.path): \(error.localizedDescription)")
                    continue
                }
                for child in children {
                    do {
                        try fm.removeItem(at: child)
                    } catch {
                        failures.append("\(child.lastPathComponent): \(error.localizedDescription)")
                    }
                }
            }
            return failures
        }.value
    }

    private static func directorySize(at url: URL) throws -> Int64 {
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) else {
            return 0
        }

        if !isDir.boolValue {
            let v = try url.resourceValues(forKeys: [.fileSizeKey])
            return Int64(v.fileSize ?? 0)
        }

        guard
            let enumerator = FileManager.default.enumerator(
                at: url,
                includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey],
                options: [.skipsPackageDescendants],
                errorHandler: { _, _ in true }
            )
        else {
            return 0
        }

        var total: Int64 = 0
        while let item = enumerator.nextObject() as? URL {
            guard let rv = try? item.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
                  rv.isRegularFile == true
            else {
                continue
            }
            total += Int64(rv.fileSize ?? 0)
        }
        return total
    }
}
