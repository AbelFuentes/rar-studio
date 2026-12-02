import SwiftUI

/// Application entry point.
///
/// `AppState` is created once per scene and injected into the environment, so every
/// screen observes the same navigation state and the same dashboard view model.
@main
@MainActor
struct RARStudioApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    @State private var appState = AppState()

    var body: some Scene {
        Window("RAR Studio", id: "main") {
            AppShellView()
                .environment(appState)
                .preferredColorScheme(.dark)
                .frame(minWidth: 900, minHeight: 620)
                .task {
                    #if DEBUG
                    appState.loadLaunchArchivesIfRequested()
                    #endif
                }
        }
        .defaultSize(width: 1180, height: 760)
        .windowResizability(.contentMinSize)
        .commands {
            // The app is document-less; the default "New" item would be misleading.
            CommandGroup(replacing: .newItem) {}
        }
    }
}
