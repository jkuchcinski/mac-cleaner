import Combine
import Foundation

@MainActor
public final class DockerCleanupViewModel: ObservableObject {
    @Published public var candidates: [DockerImageCandidate] = []
    @Published public var isScanning = false
    @Published public var isCleaning = false
    @Published public var scanStatus: String = ""
    @Published public var maxRiskShown: Int = 5
    @Published public var sessionReclaimedBytes: Int64 = 0
    @Published public var lastSummary: String?
    @Published public var dockerErrorLines: [String] = []

    public init() {}

    public var visibleCandidates: [DockerImageCandidate] {
        candidates.filter { $0.risk <= maxRiskShown }
    }

    public func setSelected(candidateId: String, selected: Bool) {
        let id = candidateId
        let sel = selected
        Task { @MainActor [weak self] in
            guard let self else { return }
            guard let idx = self.candidates.firstIndex(where: { $0.id == id }) else { return }
            self.candidates[idx].isSelected = sel
        }
    }

    public func scan() {
        guard !isScanning else { return }
        isScanning = true
        scanStatus = MacCleanerCoreL10n.message("docker.vm.connecting")
        dockerErrorLines = []
        candidates = []

        Task {
            do {
                let found = try await Task.detached(priority: .userInitiated) {
                    try DockerScanService.scanUnusedImages()
                }.value
                await MainActor.run {
                    self.candidates = found
                    self.scanStatus = MacCleanerCoreL10n.message("docker.vm.unused_images", found.count)
                    self.isScanning = false
                }
            } catch {
                await MainActor.run {
                    self.isScanning = false
                    self.scanStatus = ""
                    let msg = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                    self.dockerErrorLines = [msg]
                }
            }
        }
    }

    public func clean() async {
        guard !isCleaning else { return }
        isCleaning = true
        dockerErrorLines = []
        let sel = candidates.filter(\.isSelected)
        let result = await DockerCleanupService.removeImages(selected: sel)
        isCleaning = false

        if !result.failures.isEmpty {
            dockerErrorLines = result.failures.map { "\($0.reference): \($0.message)" }
        }

        sessionReclaimedBytes += result.removedBytes

        let failedRefs = Set(result.failures.map(\.reference))
        candidates.removeAll { candidate in
            candidate.isSelected && !failedRefs.contains(candidate.rmiReference)
        }

        for i in candidates.indices where failedRefs.contains(candidates[i].rmiReference) {
            candidates[i].isSelected = false
        }

        if result.removedBytes > 0 {
            lastSummary = MacCleanerCoreL10n.message(
                "docker.vm.removed",
                ByteFormat.display(bytes: result.removedBytes)
            )
        } else if result.failures.isEmpty, sel.isEmpty {
            lastSummary = MacCleanerCoreL10n.message("docker.vm.no_images_selected")
        } else if result.failures.isEmpty {
            lastSummary = nil
        }
    }
}
