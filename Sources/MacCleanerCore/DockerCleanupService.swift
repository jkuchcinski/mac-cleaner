import Foundation

public struct DockerImageRemoveFailure: Sendable {
    public let reference: String
    public let message: String

    public init(reference: String, message: String) {
        self.reference = reference
        self.message = message
    }
}

public enum DockerCleanupService: Sendable {
    /// Usuwa zaznaczone obrazy (`docker rmi`). Zwraca szacunkowy zwolniony rozmiar i błędy per referencja.
    public static func removeImages(selected: [DockerImageCandidate]) async -> (removedBytes: Int64, failures: [DockerImageRemoveFailure]) {
        let sel = selected.filter(\.isSelected)
        var uniqRefs: [String] = []
        var seen = Set<String>()
        for c in sel {
            let r = c.rmiReference
            if seen.insert(r).inserted {
                uniqRefs.append(r)
            }
        }

        var removedBytes: Int64 = 0
        var failures: [DockerImageRemoveFailure] = []

        for ref in uniqRefs {
            do {
                try await Task.detached(priority: .userInitiated) {
                    _ = try DockerCLI.run(arguments: ["rmi", ref])
                }.value
                let contrib = sel.filter { $0.rmiReference == ref }.map(\.sizeBytes).max() ?? 0
                removedBytes += contrib
            } catch {
                let msg = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                failures.append(DockerImageRemoveFailure(reference: ref, message: msg))
            }
        }

        return (removedBytes, failures)
    }
}
