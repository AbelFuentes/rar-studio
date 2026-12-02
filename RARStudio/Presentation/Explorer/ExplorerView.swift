import SwiftUI

/// Archive Explorer: archive selector, hierarchical contents and details.
struct ExplorerView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var viewModel = appState.explorer

        VStack(alignment: .leading, spacing: RARTheme.Spacing.md) {
            ExplorerHeader(viewModel: viewModel)

            HStack(alignment: .top, spacing: RARTheme.Spacing.md) {
                ArchiveSelectorPanel(viewModel: viewModel)
                    .frame(width: 226)
                    .frame(maxHeight: .infinity)

                ArchiveTreePanel(viewModel: viewModel)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                EntryDetailsPanel(viewModel: viewModel)
                    .frame(width: 244)
                    .frame(maxHeight: .infinity)
            }
            .frame(maxHeight: .infinity)
        }
        .padding(RARTheme.Layout.screenPadding)
        .task { viewModel.synchronize() }
        .onChange(of: viewModel.selectedItemID) { _, _ in viewModel.synchronize() }
        .onChange(of: viewModel.selectedItem?.inspection?.id) { _, _ in viewModel.synchronize() }
        .onChange(of: viewModel.items.map(\.id)) { _, _ in viewModel.synchronize() }
        .onChange(of: viewModel.searchQuery) { _, _ in viewModel.applySearch() }
        .sheet(isPresented: $viewModel.isPasswordPromptPresented) {
            PasswordPromptSheet(
                archiveName: viewModel.selectedItem?.name ?? "Archive",
                errorMessage: viewModel.passwordErrorMessage,
                onSubmit: { viewModel.submitPassword($0) },
                onCancel: { viewModel.cancelPasswordPrompt() }
            )
        }
    }
}

#Preview {
    ZStack {
        GlassBackground()
        ExplorerView()
            .environment(AppState())
    }
    .frame(width: 1080, height: 720)
    .preferredColorScheme(.dark)
}
