import AppKit
import SwiftUI

/// Arkusz z przewijaną listą błędów zamiast jednego olbrzymiego alertu.
struct CleanErrorsSheet: View {
    let title: String
    let intro: String
    let lines: [String]
    let onDismiss: () -> Void

    init(
        title: String = "Część pozycji nie trafiła do Kosza",
        intro: String? = nil,
        lines: [String],
        onDismiss: @escaping () -> Void
    ) {
        self.title = title
        self.intro = intro ?? Self.defaultFileIntro(count: lines.count)
        self.lines = lines
        self.onDismiss = onDismiss
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.title2.weight(.semibold))
                Text(intro)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding()

            Divider()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.system(.caption, design: .default))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding()
            }

            Divider()

            HStack {
                Button("Kopiuj listę") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(lines.joined(separator: "\n"), forType: .string)
                }
                Spacer()
                Button("Zamknij") {
                    onDismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding()
        }
        .frame(minWidth: 560, minHeight: 420)
        .onExitCommand {
            onDismiss()
        }
    }

    private static func defaultFileIntro(count: Int) -> String {
        "Liczba komunikatów: \(count). Często przyczyną jest to, że pliki są używane przez inne aplikacje, " +
            "system blokuje przeniesienie (np. foldery chronione) albo aplikacja nie ma „Pełnego dostępu do dysku” " +
            "w Ustawieniach systemowych → Prywatność i bezpieczeństwo."
    }
}
