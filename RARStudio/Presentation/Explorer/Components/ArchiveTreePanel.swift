import SwiftUI

/// Middle column: hierarchical archive contents with search-aware rows.
struct ArchiveTreePanel: View {
    let viewModel: ExplorerViewModel

    private enum PanelState {
        case noSelection
        case passwordRequired
        case failure(ArchiveInspectionError)
        case unsupported(String)
        case loading
        case emptyArchive
        case noMatches
        case rows
    }

    var body: some View {
        GlassPanel(padding: 12) {
            VStack(alignment: .leading, spacing: 0) {
                SectionHeader(title: "Contents", subtitle: viewModel.entryCountDescription)

                Divider()
                    .overlay(RARColor.stroke)
                    .padding(.vertical, RARTheme.Spacing.sm)

                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch state {
        case .noSelection:
            EmptyStateView(
                systemImage: "archivebox",
                title: "No archive selected",
                message: "Choose an archive on the left to browse its folder tree."
            )
            .frame(maxHeight: .infinity)

        case .passwordRequired:
            passwordState

        case let .failure(error):
            InspectionErrorView(
                error: error,
                onRetry: error.isRetryable ? { Task { await viewModel.refreshSelected() } } : nil,
                onEnterPassword: error.isPasswordRelated ? { viewModel.requestPassword() } : nil
            )
            .frame(maxHeight: .infinity)

        case let .unsupported(reason):
            EmptyStateView(
                systemImage: "questionmark.folder",
                title: reason,
                message: "This file is kept in the session but cannot be inspected as a RAR archive."
            )
            .frame(maxHeight: .infinity)

        case .loading:
            VStack(spacing: RARTheme.Spacing.sm) {
                ProgressView()
                    .controlSize(.small)
                    .tint(RARColor.accent)
                Text("Inspecting archive…")
                    .font(RARTheme.Typography.caption)
                    .foregroundStyle(RARColor.textSecondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityIdentifier("explorer.loading")

        case .emptyArchive:
            EmptyStateView(
                systemImage: "tray",
                title: "This archive is empty",
                message: "lsar reported no entries in this archive."
            )
            .frame(maxHeight: .infinity)

        case .noMatches:
            EmptyStateView(
                systemImage: "magnifyingglass",
                title: "No matching entries",
                message: "Nothing in this archive matches “\(viewModel.searchQuery)”."
            )
            .frame(maxHeight: .infinity)

        case .rows:
            rows
        }
    }

    private var rows: some View {
        ScrollView {
            LazyVStack(spacing: 1) {
                ForEach(viewModel.rows) { row in
                    ArchiveEntryRow(
                        row: row,
                        isSelected: row.id == viewModel.selectedEntryID,
                        isSearchMatch: viewModel.matchedIDs.contains(row.id),
                        onToggle: { viewModel.toggleExpanded(row.id) },
                        onSelect: { viewModel.selectEntry(row.id) }
                    )
                }
            }
            .padding(.vertical, 2)
        }
        .accessibilityIdentifier("explorer.tree")
    }

    private var passwordState: some View {
        VStack(spacing: RARTheme.Spacing.sm) {
            Image(systemName: "lock.fill")
                .font(.system(size: 22, weight: .light))
                .foregroundStyle(RARColor.warning)

            Text("This archive is password protected")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(RARColor.textSecondary)

            Text("Enter the password to list its contents. It is used once and never stored.")
                .font(RARTheme.Typography.caption)
                .foregroundStyle(RARColor.textTertiary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)

            Button("Enter Password…") {
                viewModel.requestPassword()
            }
            .buttonStyle(GlassButtonStyle(prominence: .primary))
            .padding(.top, RARTheme.Spacing.xs)
            .accessibilityIdentifier("explorer.enterPassword")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var state: PanelState {
        guard let item = viewModel.selectedItem else { return .noSelection }

        switch item.status {
        case .passwordRequired:
            return .passwordRequired
        case let .failed(error):
            return error.isPasswordRelated ? .passwordRequired : .failure(error)
        case let .unsupported(reason):
            return .unsupported(reason)
        case .inspecting:
            return item.inspection == nil ? .loading : (viewModel.rows.isEmpty ? .noMatches : .rows)
        case .notInspected:
            return item.inspection == nil ? .loading : .rows
        case .inspected:
            guard let inspection = item.inspection else { return .loading }
            if inspection.isEmpty { return .emptyArchive }
            if viewModel.rows.isEmpty { return .noMatches }
            return .rows
        }
    }
}

#Preview {
    ZStack {
        GlassBackground()
        ArchiveTreePanel(viewModel: ExplorerViewModel.preview())
            .frame(width: 560, height: 480)
            .padding(24)
    }
    .frame(width: 640, height: 540)
    .preferredColorScheme(.dark)
}
