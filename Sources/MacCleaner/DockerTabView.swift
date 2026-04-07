import MacCleanerCore
import SwiftUI

struct DockerTabView: View {
    @EnvironmentObject private var model: DockerCleanupViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Divider()
            if let summary = model.lastSummary, !summary.isEmpty {
                Text(summary)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            if model.sessionReclaimedBytes > 0 {
                Text(MacCleanerL10n.ui("docker.session_fmt", ByteFormat.display(bytes: model.sessionReclaimedBytes)))
                    .font(.headline)
            }
            progressSection
            Divider()
            dockerTable
            Spacer(minLength: 0)
            Text("docker.footer")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(16)
        .sheet(isPresented: Binding(
            get: { !model.dockerErrorLines.isEmpty },
            set: { if !$0 { model.dockerErrorLines = [] } }
        )) {
            CleanErrorsSheet(
                title: model.dockerErrorLines.count == 1
                    ? MacCleanerL10n.ui("docker.error_title_single")
                    : MacCleanerL10n.ui("docker.error_title_plural"),
                intro: MacCleanerL10n.ui("docker.error_intro_fmt", model.dockerErrorLines.count),
                lines: model.dockerErrorLines
            ) {
                model.dockerErrorLines = []
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("docker.title")
                .font(.subheadline.weight(.semibold))
            Text("docker.blurb")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(spacing: 12) {
                Text("docker.risk_show")
                Picker("", selection: $model.maxRiskShown) {
                    ForEach(2 ... 5, id: \.self) { r in
                        Text("\(r) — \(dockerRiskLabel(r))").tag(r)
                    }
                }
                .frame(width: 200)
                Spacer()
                Button("action.scan") {
                    model.scan()
                }
                .disabled(model.isScanning)
                Button("action.clean_selected") {
                    Task { await model.clean() }
                }
                .disabled(model.isCleaning || model.visibleCandidates.filter(\.isSelected).isEmpty)
            }
            if !model.scanStatus.isEmpty {
                Text(model.scanStatus)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var progressSection: some View {
        Group {
            if model.isScanning {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("docker.analyzing")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var dockerTable: some View {
        Table(model.visibleCandidates) {
            TableColumn("table.remove") { row in
                Toggle("", isOn: Binding(
                    get: { model.candidates.first(where: { $0.id == row.id })?.isSelected ?? false },
                    set: { model.setSelected(candidateId: row.id, selected: $0) }
                ))
                .labelsHidden()
            }
            .width(44)
            TableColumn("table.image") { row in
                Text(row.displayReference)
                    .lineLimit(2)
                    .help(row.imageId)
            }
            .width(min: 180)
            TableColumn("table.size") { row in
                Text(ByteFormat.display(bytes: row.sizeBytes))
                    .monospacedDigit()
            }
            .width(100)
            TableColumn("table.risk") { row in
                Text("\(row.risk) — \(dockerRiskLabel(row.risk))")
                    .foregroundStyle(dockerRiskColor(row.risk))
            }
            .width(min: 120)
        }
    }

    private func dockerRiskLabel(_ r: Int) -> String {
        switch r {
        case 2: return MacCleanerL10n.ui("docker.risk.2")
        case 3: return MacCleanerL10n.ui("docker.risk.3")
        default: return riskLabelGeneric(r)
        }
    }

    private func riskLabelGeneric(_ r: Int) -> String {
        guard (1 ... 5).contains(r) else { return MacCleanerL10n.ui("risk.unknown") }
        return MacCleanerL10n.ui("risk.\(r)")
    }

    private func dockerRiskColor(_ r: Int) -> Color {
        switch r {
        case 2: return .mint
        case 3: return .orange
        case 4: return .red.opacity(0.85)
        case 5: return .red
        default: return .secondary
        }
    }
}

#Preview("Docker") {
    DockerTabView()
        .environmentObject(DockerCleanupViewModel())
}
