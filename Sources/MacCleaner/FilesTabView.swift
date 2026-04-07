import MacCleanerCore
import SwiftUI

struct FilesTabView: View {
    @EnvironmentObject private var model: MacCleanerViewModel

    @State private var showEmptyTrashStep1 = false
    @State private var showEmptyTrashStep2 = false
    @State private var emptyTrashError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            controls
            Divider()
            if let summary = model.lastSessionSummary, !summary.isEmpty {
                Text(summary)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 4)
            }
            if model.sessionProcessedBytes > 0 {
                Text(MacCleanerL10n.ui("files.session_total_fmt", ByteFormat.display(bytes: model.sessionProcessedBytes)))
                    .font(.headline)
            }
            progressSection
            Divider()
            candidateTable
            Spacer(minLength: 0)
            Text("files.full_disk_hint")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(16)
        .onAppear {
            model.refreshTrashEstimate()
        }
        .sheet(isPresented: Binding(
            get: { !model.cleanErrorLines.isEmpty },
            set: { if !$0 { model.cleanErrorLines = [] } }
        )) {
            CleanErrorsSheet(lines: model.cleanErrorLines) {
                model.cleanErrorLines = []
            }
        }
        .alert("alert.empty_trash.title", isPresented: $showEmptyTrashStep1) {
            Button("alert.empty_trash.cancel", role: .cancel) {}
            Button("alert.empty_trash.next", role: .destructive) {
                showEmptyTrashStep1 = false
                DispatchQueue.main.async {
                    showEmptyTrashStep2 = true
                }
            }
        } message: {
            Text(
                MacCleanerL10n.ui(
                    "alert.empty_trash.message_fmt",
                    ByteFormat.display(bytes: model.trashEstimateBytes ?? 0)
                )
            )
        }
        .alert("alert.confirm_empty.title", isPresented: $showEmptyTrashStep2) {
            Button("alert.empty_trash.cancel", role: .cancel) {}
            Button("action.empty_trash_confirm", role: .destructive) {
                Task {
                    do {
                        _ = try await model.performEmptyTrash()
                    } catch {
                        emptyTrashError = error.localizedDescription
                    }
                }
            }
        } message: {
            Text("alert.confirm_empty.message")
        }
        .alert("alert.trash_failed.title", isPresented: Binding(
            get: { emptyTrashError != nil },
            set: { if !$0 { emptyTrashError = nil } }
        )) {
            Button("button.ok", role: .cancel) { emptyTrashError = nil }
        } message: {
            Text(emptyTrashError ?? "")
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("files.presets_title")
                .font(.subheadline.weight(.semibold))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), alignment: .leading)], alignment: .leading, spacing: 6) {
                ForEach(BuiltinRules.Preset.allCases) { preset in
                    Toggle(isOn: Binding(
                        get: { model.enabledPresets.contains(preset) },
                        set: { on in
                            if on { model.enabledPresets.insert(preset) }
                            else { model.enabledPresets.remove(preset) }
                        }
                    )) {
                        Text(MacCleanerCoreL10n.message(preset.localizationKey))
                            .font(.caption)
                    }
                }
            }
            Toggle("files.skip_cloud", isOn: $model.skipCloudFolders)
                .font(.caption)
            HStack(spacing: 12) {
                Text("files.risk_show")
                Picker("", selection: $model.maxRiskShown) {
                    ForEach(1 ... 5, id: \.self) { r in
                        Text("\(r) — \(riskLabel(r))").tag(r)
                    }
                }
                .frame(width: 220)
                Spacer()
                Button("action.scan") {
                    model.scan()
                }
                .disabled(model.isScanning || model.enabledPresets.isEmpty)
                if model.isScanning {
                    Button("action.cancel_scan") {
                        model.cancelScan()
                    }
                }
                Button("action.clean_selected") {
                    Task { await model.clean() }
                }
                .disabled(model.isCleaning || model.visibleCandidates.filter(\.isSelected).isEmpty)
                Button("action.estimate_trash") {
                    model.refreshTrashEstimate()
                }
                Button("action.empty_trash") {
                    model.refreshTrashEstimate()
                    showEmptyTrashStep1 = true
                }
                .disabled(model.isEmptyingTrash)
            }
            if let est = model.trashEstimateBytes {
                Text(MacCleanerL10n.ui("files.trash_estimate_fmt", ByteFormat.display(bytes: est)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var progressSection: some View {
        Group {
            if model.isScanning {
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView()
                    Text(
                        MacCleanerL10n.ui(
                            "files.progress_fmt",
                            model.scanProgress.itemsProcessed,
                            model.scanProgress.candidatesFound,
                            model.scanProgress.skippedCloudItems
                        )
                    )
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var candidateTable: some View {
        Table(model.visibleCandidates) {
            TableColumn("table.remove") { row in
                Toggle("", isOn: Binding(
                    get: { model.candidates.first(where: { $0.id == row.id })?.isSelected ?? false },
                    set: { model.setSelected(candidateId: row.id, selected: $0) }
                ))
                .labelsHidden()
            }
            .width(44)
            TableColumn("table.path") { row in
                Text(shortPath(row.displayPath))
                    .help(row.displayPath)
            }
            .width(min: 200)
            TableColumn("table.size") { row in
                Text(ByteFormat.display(bytes: row.sizeBytes))
                    .monospacedDigit()
            }
            .width(100)
            TableColumn("table.category") { row in
                Text(MacCleanerCoreL10n.message(row.category))
                    .lineLimit(2)
            }
            .width(min: 140)
            TableColumn("table.risk") { row in
                Text("\(row.risk) — \(riskLabel(row.risk))")
                    .foregroundStyle(riskColor(row.risk))
            }
            .width(min: 120)
            TableColumn("table.admin") { row in
                Text(row.requiresAdmin ? MacCleanerL10n.ui("label.yes") : MacCleanerL10n.ui("label.no"))
            }
            .width(52)
        }
    }

    private func shortPath(_ path: String) -> String {
        if path.count <= 90 { return path }
        return "…" + path.suffix(87)
    }

    private func riskLabel(_ r: Int) -> String {
        guard (1 ... 5).contains(r) else { return MacCleanerL10n.ui("risk.unknown") }
        return MacCleanerL10n.ui("risk.\(r)")
    }

    private func riskColor(_ r: Int) -> Color {
        switch r {
        case 1: return .green
        case 2: return .mint
        case 3: return .orange
        case 4: return .red.opacity(0.85)
        case 5: return .red
        default: return .secondary
        }
    }
}

#Preview("Pliki") {
    FilesTabView()
        .environmentObject(MacCleanerViewModel())
}
