import Combine
import Foundation

@MainActor
public final class MacCleanerViewModel: ObservableObject {
    @Published public var candidates: [Candidate] = []
    @Published public var scanProgress = ScanProgress()
    @Published public var isScanning = false
    @Published public var isCleaning = false
    @Published public var isEmptyingTrash = false

    @Published public var enabledPresets: Set<BuiltinRules.Preset> = [
        .userCaches,
        .userLogs,
        .xcodeDerivedData,
    ]
    @Published public var skipCloudFolders: Bool = true
    @Published public var maxRiskShown: Int = 5

    @Published public var sessionProcessedBytes: Int64 = 0
    @Published public var lastSessionSummary: String?

    @Published public var trashEstimateBytes: Int64?
    /// Komunikaty z ostatniego „Wyczyść” (pusta = brak błędów). Prezentowane w osobnym arkuszu z przewijaniem.
    @Published public var cleanErrorLines: [String] = []

    private let scanCancelState = CancelState()

    public init() {}

    public var visibleCandidates: [Candidate] {
        candidates.filter { $0.risk <= maxRiskShown }.sorted { $0.sizeBytes > $1.sizeBytes }
    }

    /// Aktualizacja odłożona w czasie — unika reentrancji w delegacie `NSTableView` przy `Toggle` w `Table` (ostrzeżenie systemowe).
    public func setSelected(candidateId: UUID, selected: Bool) {
        let id = candidateId
        let sel = selected
        Task { @MainActor [weak self] in
            guard let self else { return }
            guard let idx = self.candidates.firstIndex(where: { $0.id == id }) else { return }
            self.candidates[idx].isSelected = sel
        }
    }

    public func selectAllVisible(_ selected: Bool) {
        let visibleIds = Set(visibleCandidates.map(\.id))
        for i in candidates.indices where visibleIds.contains(candidates[i].id) {
            candidates[i].isSelected = selected
        }
    }

    public func cancelScan() {
        scanCancelState.cancel()
    }

    public func scan() {
        guard !isScanning else { return }
        scanCancelState.reset()
        isScanning = true
        cleanErrorLines = []
        candidates = []
        scanProgress = ScanProgress()

        let rules = BuiltinRules.rules(for: enabledPresets)
        let cloud = CloudScanExclusions(skipCloudRoots: skipCloudFolders)
        let cancelBox = scanCancelState

        Task {
            let found = await ScanEngine.scan(
                rules: rules,
                cloudExclusions: cloud,
                shouldCancel: {
                    cancelBox.isCancelled()
                },
                onProgress: { [weak self] p in
                    Task { @MainActor in
                        self?.scanProgress = p
                    }
                }
            )
            await MainActor.run {
                self.candidates = found
                self.isScanning = false
                self.scanProgress = ScanProgress(
                    itemsProcessed: self.scanProgress.itemsProcessed,
                    candidatesFound: found.count,
                    skippedCloudItems: self.scanProgress.skippedCloudItems
                )
            }
        }
    }

    public func clean() async {
        guard !isCleaning else { return }
        isCleaning = true
        cleanErrorLines = []
        let result = await CleanService.clean(candidates: candidates)
        isCleaning = false

        if !result.errors.isEmpty {
            cleanErrorLines = result.errors
        }

        var parts: [String] = []
        if result.movedToTrashBytes > 0 {
            parts.append(
                MacCleanerCoreL10n.message(
                    "vm.clean.moved_trash",
                    ByteFormat.display(bytes: result.movedToTrashBytes)
                )
            )
        }
        if result.privilegedRemovedBytes > 0 {
            parts.append(
                MacCleanerCoreL10n.message(
                    "vm.clean.admin_removed",
                    ByteFormat.display(bytes: result.privilegedRemovedBytes)
                )
            )
        }
        if result.successBytes == 0, result.errors.isEmpty {
            parts.append(MacCleanerCoreL10n.message("vm.clean.none_selected"))
        }

        sessionProcessedBytes += result.successBytes
        lastSessionSummary = parts.joined(separator: " ")

        if result.errors.isEmpty {
            candidates.removeAll { $0.isSelected }
        }
    }

    public func refreshTrashEstimate() {
        Task {
            let est = await TrashService.estimateTrashSizeBytes()
            await MainActor.run {
                self.trashEstimateBytes = est
            }
        }
    }

    public func performEmptyTrash() async throws -> Int64 {
        isEmptyingTrash = true
        defer { isEmptyingTrash = false }
        let removed = try await TrashService.emptyTrash()
        sessionProcessedBytes += removed
        lastSessionSummary = MacCleanerCoreL10n.message(
            "vm.trash.emptied",
            ByteFormat.display(bytes: removed)
        )
        trashEstimateBytes = 0
        return removed
    }
}
