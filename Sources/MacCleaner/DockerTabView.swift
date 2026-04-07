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
                Text("Ta sesja (Docker, szac.): \(ByteFormat.display(bytes: model.sessionReclaimedBytes))")
                    .font(.headline)
            }
            progressSection
            Divider()
            dockerTable
            Spacer(minLength: 0)
            Text(
                "Wymagany jest Docker Desktop (silnik uruchomiony) oraz CLI `docker` w PATH. " +
                    "„Nieużywany” = żaden kontener (także zatrzymany) nie wskazuje tego obrazu. " +
                    "Usuwanie obrazu nie kasuje wolumenów."
            )
            .font(.caption2)
            .foregroundStyle(.tertiary)
        }
        .padding(16)
        .sheet(isPresented: Binding(
            get: { !model.dockerErrorLines.isEmpty },
            set: { if !$0 { model.dockerErrorLines = [] } }
        )) {
            CleanErrorsSheet(
                title: model.dockerErrorLines.count == 1 ? "Docker" : "Błędy Dockera",
                intro: dockerErrorIntro(count: model.dockerErrorLines.count),
                lines: model.dockerErrorLines
            ) {
                model.dockerErrorLines = []
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Obrazy Docker")
                .font(.subheadline.weight(.semibold))
            Text(
                "Skan wykrywa obrazy, do których nie odnosi się żaden kontener. " +
                    "Ryzyko 2 — warstwy wiszące (repozytorium „<none>”), 3 — otagowane, ale nieużywane."
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            HStack(spacing: 12) {
                Text("Pokaż z ryzykiem do:")
                Picker("", selection: $model.maxRiskShown) {
                    ForEach(2 ... 5, id: \.self) { r in
                        Text("\(r) — \(dockerRiskLabel(r))").tag(r)
                    }
                }
                .frame(width: 200)
                Spacer()
                Button("Skanuj") {
                    model.scan()
                }
                .disabled(model.isScanning)
                Button("Wyczyść zaznaczone") {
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
                    Text("Analiza obrazów i kontenerów…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var dockerTable: some View {
        Table(model.visibleCandidates) {
            TableColumn("Usuń") { row in
                Toggle("", isOn: Binding(
                    get: { model.candidates.first(where: { $0.id == row.id })?.isSelected ?? false },
                    set: { model.setSelected(candidateId: row.id, selected: $0) }
                ))
                .labelsHidden()
            }
            .width(44)
            TableColumn("Obraz") { row in
                Text(row.displayReference)
                    .lineLimit(2)
                    .help(row.imageId)
            }
            .width(min: 180)
            TableColumn("Rozmiar") { row in
                Text(ByteFormat.display(bytes: row.sizeBytes))
                    .monospacedDigit()
            }
            .width(100)
            TableColumn("Ryzyko") { row in
                Text("\(row.risk) — \(dockerRiskLabel(row.risk))")
                    .foregroundStyle(dockerRiskColor(row.risk))
            }
            .width(min: 120)
        }
    }

    private func dockerRiskLabel(_ r: Int) -> String {
        switch r {
        case 2: "wiszący / pośredni"
        case 3: "nieużywany (tag)"
        default: riskLabelGeneric(r)
        }
    }

    private func riskLabelGeneric(_ r: Int) -> String {
        switch r {
        case 1: "niski"
        case 2: "niski+"
        case 3: "średni"
        case 4: "wysoki"
        case 5: "niebezpieczny"
        default: "?"
        }
    }

    private func dockerErrorIntro(count: Int) -> String {
        "Liczba komunikatów: \(count). Sprawdź, czy Docker Desktop jest uruchomiony, obraz nie jest używany przez kontener " +
            "lub warstwę nadrzędną, oraz czy masz uprawnienia do `docker rmi`."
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
