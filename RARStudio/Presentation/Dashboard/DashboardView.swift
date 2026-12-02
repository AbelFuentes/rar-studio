import SwiftUI

/// Landing screen: import surface, session statistics and recent activity.
struct DashboardView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        let viewModel = appState.dashboard

        ScrollView {
            VStack(alignment: .leading, spacing: RARTheme.Spacing.lg) {
                DashboardHeader(isImporting: viewModel.isSelectingArchives) {
                    Task { await viewModel.selectArchives() }
                }

                ImportDropZone(
                    isImporting: viewModel.isSelectingArchives,
                    onBrowse: {
                        Task { await viewModel.selectArchives() }
                    },
                    onDropFiles: { urls in
                        MainActor.assumeIsolated {
                            viewModel.addArchives(at: urls)
                        }
                    }
                )

                StatisticsGrid(statistics: viewModel.statistics)

                RecentActivityPanel()

                if !viewModel.items.isEmpty {
                    SessionArchivesCard(items: viewModel.items) { itemID in
                        appState.openInExplorer(itemID: itemID)
                    }
                }
            }
            .padding(RARTheme.Layout.screenPadding)
            .frame(maxWidth: RARTheme.Layout.contentWidth, alignment: .leading)
        }
        .scrollIndicators(.automatic)
    }
}

#Preview {
    ZStack {
        GlassBackground()
        DashboardView()
            .environment(AppState())
    }
    .frame(width: 980, height: 720)
    .preferredColorScheme(.dark)
}
