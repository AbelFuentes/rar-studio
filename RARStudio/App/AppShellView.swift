import SwiftUI

/// Root window content: a persistent sidebar plus the selected destination.
struct AppShellView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var appState = appState

        NavigationSplitView {
            SidebarView(selection: $appState.destination)
                .navigationSplitViewColumnWidth(
                    min: RARTheme.Layout.sidebarMinWidth,
                    ideal: RARTheme.Layout.sidebarWidth,
                    max: RARTheme.Layout.sidebarMaxWidth
                )
        } detail: {
            ZStack {
                GlassBackground()

                detailContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .navigationTitle(appState.destination.title)
        .background(RARColor.background)
    }

    @ViewBuilder
    private var detailContent: some View {
        switch appState.destination {
        case .dashboard:
            DashboardView()
        case .explorer:
            ExplorerView()
        case .extraction:
            ExtractionView()
        case .history:
            HistoryView()
        case .settings:
            SettingsView()
        }
    }
}

#Preview {
    AppShellView()
        .environment(AppState())
        .preferredColorScheme(.dark)
        .frame(width: 1180, height: 760)
}
