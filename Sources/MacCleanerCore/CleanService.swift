import AppKit
import Foundation

public struct CleanResult: Sendable {
    public var successBytes: Int64
    public var movedToTrashBytes: Int64
    public var privilegedRemovedBytes: Int64
    public var errors: [String]

    public init(
        successBytes: Int64 = 0,
        movedToTrashBytes: Int64 = 0,
        privilegedRemovedBytes: Int64 = 0,
        errors: [String] = []
    ) {
        self.successBytes = successBytes
        self.movedToTrashBytes = movedToTrashBytes
        self.privilegedRemovedBytes = privilegedRemovedBytes
        self.errors = errors
    }
}

public enum CleanService: Sendable {
    /// Moves user-space candidates to Trash; removes admin candidates via one privileged shell batch (allowlist only).
    public static func clean(candidates: [Candidate]) async -> CleanResult {
        let selected = candidates.filter(\.isSelected)
        var errors: [String] = []
        var movedToTrashBytes: Int64 = 0
        var privilegedRemovedBytes: Int64 = 0

        let userItems = selected.filter { !$0.requiresAdmin }
        let adminItems = selected.filter { $0.requiresAdmin }

        for item in userItems {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                NSWorkspace.shared.recycle([item.url]) { _, error in
                    if let error {
                        errors.append(
                            MacCleanerCoreL10n.message(
                                "clean.error.recycle",
                                item.displayPath,
                                error.localizedDescription
                            )
                        )
                    } else {
                        movedToTrashBytes += item.sizeBytes
                    }
                    continuation.resume()
                }
            }
        }

        let allowedAdmin = adminItems.filter { PrivilegedPathAllowlist.isAllowed(url: $0.url) }
        let blockedAdmin = adminItems.filter { !PrivilegedPathAllowlist.isAllowed(url: $0.url) }
        for item in blockedAdmin {
            errors.append(
                MacCleanerCoreL10n.message("clean.error.admin_not_allowed", item.displayPath)
            )
        }

        let paths = allowedAdmin.map(\.displayPath)
        if !paths.isEmpty {
            do {
                try await PrivilegedRemoval.remove(paths: paths)
                privilegedRemovedBytes += allowedAdmin.reduce(0) { $0 + $1.sizeBytes }
            } catch {
                errors.append(
                    MacCleanerCoreL10n.message(
                        "clean.error.admin_failed",
                        error.localizedDescription
                    )
                )
            }
        }

        let successBytes = movedToTrashBytes + privilegedRemovedBytes
        return CleanResult(
            successBytes: successBytes,
            movedToTrashBytes: movedToTrashBytes,
            privilegedRemovedBytes: privilegedRemovedBytes,
            errors: errors
        )
    }
}

private enum PrivilegedRemoval: Sendable {
    static func remove(paths: [String]) async throws {
        guard !paths.isEmpty else { return }

        let name = "MacCleaner-\(UUID().uuidString).list"
        let listFile = URL(fileURLWithPath: "/tmp/\(name)")
        let payload = paths.joined(separator: "\n") + "\n"
        try payload.write(to: listFile, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: listFile) }

        let listPath = listFile.path
        let inner =
            "while IFS= read -r p; do if [ -n \"$p\" ]; then /bin/rm -rf -- \"$p\"; fi; done < \(listPath)"
        let bashCmd = "/bin/bash -o pipefail -c " + shDoubleQuoted(inner)

        let appleScript =
            "do shell script " + appleScriptStringLiteral(bashCmd) + " with administrator privileges"

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", appleScript]

        let errPipe = Pipe()
        let outPipe = Pipe()
        process.standardError = errPipe
        process.standardOutput = outPipe

        try process.run()
        process.waitUntilExit()

        if process.terminationStatus != 0 {
            let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
            let msg =
                String(data: errData, encoding: .utf8)
                ?? MacCleanerCoreL10n.message("clean.error.exit_code", process.terminationStatus)
            throw NSError(
                domain: "MacCleaner",
                code: Int(process.terminationStatus),
                userInfo: [NSLocalizedDescriptionKey: msg.trimmingCharacters(in: .whitespacesAndNewlines)]
            )
        }
    }

    /// Double-quoted AppleScript string literal content.
    private static func appleScriptStringLiteral(_ s: String) -> String {
        let escaped = s
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        return "\"\(escaped)\""
    }

    /// Wrap `s` in double quotes for `/bin/bash -c "..."` (escape \\ and ").
    private static func shDoubleQuoted(_ s: String) -> String {
        let escaped = s
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        return "\"\(escaped)\""
    }
}
