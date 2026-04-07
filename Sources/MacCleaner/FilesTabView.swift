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
                Text("Ta sesja (przetworzono łącznie): \(ByteFormat.display(bytes: model.sessionProcessedBytes))")
                    .font(.headline)
            }
            progressSection
            Divider()
            candidateTable
            Spacer(minLength: 0)
            Text(
                "Jeśli skan nie widzi części ~/Library, nadaj aplikacji Pełny dostęp do dysku: Ustawienia systemowe → Prywatność i bezpieczeństwo → Pełny dostęp do dysku."
            )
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
        .alert("Opróżnić Kosz?", isPresented: $showEmptyTrashStep1) {
            Button("Anuluj", role: .cancel) {}
            Button("Dalej", role: .destructive) {
                showEmptyTrashStep1 = false
                DispatchQueue.main.async {
                    showEmptyTrashStep2 = true
                }
            }
        } message: {
            Text(
                "Zostanie trwale usunięta cała zawartość Kosza na tym koncie (także pliki wrzucone ręcznie z Findera), " +
                    "na wszystkich dostępnych woluminach. Operacja jest nieodwracalna.\n\n" +
                    "Szacowany rozmiar: \(ByteFormat.display(bytes: model.trashEstimateBytes ?? 0))."
            )
        }
        .alert("Potwierdzenie", isPresented: $showEmptyTrashStep2) {
            Button("Anuluj", role: .cancel) {}
            Button("Opróżnij Kosz", role: .destructive) {
                Task {
                    do {
                        _ = try await model.performEmptyTrash()
                    } catch {
                        emptyTrashError = error.localizedDescription
                    }
                }
            }
        } message: {
            Text("Rozumiem, że pliki znikną na stałe i nie będzie można ich przywrócić z tej aplikacji.")
        }
        .alert("Nie udało się opróżnić Kosza", isPresented: Binding(
            get: { emptyTrashError != nil },
            set: { if !$0 { emptyTrashError = nil } }
        )) {
            Button("OK", role: .cancel) { emptyTrashError = nil }
        } message: {
            Text(emptyTrashError ?? "")
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Presety skanowania")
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
                        Text(preset.rawValue)
                            .font(.caption)
                    }
                }
            }
            Toggle("Nie skanuj zawartości folderów chmurowych (iCloud Drive, OneDrive, …)", isOn: $model.skipCloudFolders)
                .font(.caption)
            HStack(spacing: 12) {
                Text("Pokaż kandydatów z ryzykiem do:")
                Picker("", selection: $model.maxRiskShown) {
                    ForEach(1 ... 5, id: \.self) { r in
                        Text("\(r) — \(riskLabel(r))").tag(r)
                    }
                }
                .frame(width: 220)
                Spacer()
                Button("Skanuj") {
                    model.scan()
                }
                .disabled(model.isScanning || model.enabledPresets.isEmpty)
                if model.isScanning {
                    Button("Anuluj skan") {
                        model.cancelScan()
                    }
                }
                Button("Wyczyść zaznaczone") {
                    Task { await model.clean() }
                }
                .disabled(model.isCleaning || model.visibleCandidates.filter(\.isSelected).isEmpty)
                Button("Oszacuj Kosz") {
                    model.refreshTrashEstimate()
                }
                Button("Opróżnij Kosz…") {
                    model.refreshTrashEstimate()
                    showEmptyTrashStep1 = true
                }
                .disabled(model.isEmptyingTrash)
            }
            if let est = model.trashEstimateBytes {
                Text("Szacunek Kosza: \(ByteFormat.display(bytes: est))")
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
                        "Przetworzono: \(model.scanProgress.itemsProcessed), " +
                            "kandydaci: \(model.scanProgress.candidatesFound), " +
                            "pominięto (chmura): \(model.scanProgress.skippedCloudItems)"
                    )
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var candidateTable: some View {
        Table(model.visibleCandidates) {
            TableColumn("Usuń") { row in
                Toggle("", isOn: Binding(
                    get: { model.candidates.first(where: { $0.id == row.id })?.isSelected ?? false },
                    set: { model.setSelected(candidateId: row.id, selected: $0) }
                ))
                .labelsHidden()
            }
            .width(44)
            TableColumn("Ścieżka") { row in
                Text(shortPath(row.displayPath))
                    .help(row.displayPath)
            }
            .width(min: 200)
            TableColumn("Rozmiar") { row in
                Text(ByteFormat.display(bytes: row.sizeBytes))
                    .monospacedDigit()
            }
            .width(100)
            TableColumn("Kategoria") { row in
                Text(row.category)
                    .lineLimit(2)
            }
            .width(min: 140)
            TableColumn("Ryzyko") { row in
                Text("\(row.risk) — \(riskLabel(row.risk))")
                    .foregroundStyle(riskColor(row.risk))
            }
            .width(min: 120)
            TableColumn("Admin") { row in
                Text(row.requiresAdmin ? "Tak" : "Nie")
            }
            .width(52)
        }
    }

    private func shortPath(_ path: String) -> String {
        if path.count <= 90 { return path }
        return "…" + path.suffix(87)
    }

    private func riskLabel(_ r: Int) -> String {
        switch r {
        case 1: "niski"
        case 2: "niski+"
        case 3: "średni"
        case 4: "wysoki"
        case 5: "niebezpieczny"
        default: "?"
        }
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
