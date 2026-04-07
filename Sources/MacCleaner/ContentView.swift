import MacCleanerCore
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var fileModel: MacCleanerViewModel
    @EnvironmentObject private var dockerModel: DockerCleanupViewModel

    var body: some View {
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
    }
}

#Preview {
    ContentView()
        .environmentObject(MacCleanerViewModel())
        .environmentObject(DockerCleanupViewModel())
}
