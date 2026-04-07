import MacCleanerCore
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var fileModel: MacCleanerViewModel
    @EnvironmentObject private var dockerModel: DockerCleanupViewModel

    private static let decentCodeURL = URL(string: "https://www.decentcode.pl")!

    var body: some View {
        VStack(spacing: 0) {
            TabView {
                FilesTabView()
                    .tabItem {
                        Label("Pliki", systemImage: "folder")
                    }
                DockerTabView()
                    .tabItem {
                        Label("Docker", systemImage: "cube.box")
                    }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            HStack(spacing: 0) {
                Text("Copyright © 2026 ")
                    .foregroundStyle(.tertiary)
                Link("Decent Code Sp. z o.o.", destination: Self.decentCodeURL)
                Text(" and Mac Cleaner contributors")
                    .foregroundStyle(.tertiary)
            }
            .font(.caption2)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    ContentView()
        .environmentObject(MacCleanerViewModel())
        .environmentObject(DockerCleanupViewModel())
}
