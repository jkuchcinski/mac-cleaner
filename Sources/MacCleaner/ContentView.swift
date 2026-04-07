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
                        Label("tab.files", systemImage: "folder")
                    }
                DockerTabView()
                    .tabItem {
                        Label("tab.docker", systemImage: "cube.box")
                    }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            HStack(spacing: 0) {
                Text("copyright.prefix")
                    .foregroundStyle(.tertiary)
                Link("copyright.company", destination: Self.decentCodeURL)
                Text("copyright.suffix")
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
