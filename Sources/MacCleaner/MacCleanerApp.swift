import AppKit
import MacCleanerCore
import SwiftUI

@main
struct MacCleanerApp: App {
    @StateObject private var fileModel = MacCleanerViewModel()
    @StateObject private var dockerModel = DockerCleanupViewModel()

    init() {
        // Bez tego binarka z SPM często nie dostaje normalnej aplikacji w Docku i okno zostaje w tle.
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup("Mac Cleaner") {
            ContentView()
                .environmentObject(fileModel)
                .environmentObject(dockerModel)
                .frame(minWidth: 780, minHeight: 520)
                .onAppear {
                    NSApp.activate(ignoringOtherApps: true)
                    if let w = NSApp.windows.first {
                        w.makeKeyAndOrderFront(nil)
                    }
                }
        }
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
    }
}
