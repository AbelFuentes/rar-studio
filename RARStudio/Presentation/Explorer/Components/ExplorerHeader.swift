import SwiftUI

/// Screen title, selected-archive summary and the explorer toolbar actions.
struct ExplorerHeader: View {
    @Bindable var viewModel: ExplorerViewModel

    var body: some View {
        HStack(alignment: .center, spacing: RARTheme.Spacing.md) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Archive Explorer")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(RARColor.textPrimary)

                HStack(spacing: RARTheme.Spacing.sm) {
                    if let item = viewModel.selectedItem {
                        Text(item.name)
                            .font(RARTheme.Typography.mono)
                            .foregroundStyle(RARColor.textSecondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .frame(maxWidth: 260, alignment: .leading)

                        if let summary = summary(for: item) {
                            Text(summary)
                                .font(RARTheme.Typography.caption)
                                .foregroundStyle(RARColor.textTertiary)
                                .lineLimit(1)
                        }

                        InspectionStatusBadge(status: item.status)
                    } else {
                        Text("No archive selected")
                            .font(RARTheme.Typography.caption)
                            .foregroundStyle(RARColor.textTertiary)
                    }
                }
                .frame(height: 20)
            }

            Spacer(minLength: RARTheme.Spacing.md)

            GlassSearchField(
                text: $viewModel.searchQuery,
                placeholder: "Search entries",
                width: 200,
                accessibilityIdentifier: "explorer.search"
            )
            .disabled(viewModel.inspection == nil)

            HStack(spacing: 6) {
                GlassIconButton(
                    systemImage: "rectangle.expand.vertical",
                    help: "Expand all",
                    isEnabled: viewModel.inspection != nil
                ) {
                    viewModel.expandAll()
                }
                .accessibilityIdentifier("explorer.expandAll")

                GlassIconButton(
                    systemImage: "rectangle.compress.vertical",
                    help: "Collapse all",
                    isEnabled: viewModel.inspection != nil
                ) {
                    viewModel.collapseAll()
                }
                .accessibilityIdentifier("explorer.collapseAll")

                GlassIconButton(
                    systemImage: "arrow.clockwise",
                    help: "Refresh inspection",
                    isEnabled: viewModel.selectedItem?.canInspect == true && viewModel.selectedItem?.status.isBusy == false
                ) {
                    Task { await viewModel.refreshSelected() }
                }
                .accessibilityIdentifier("explorer.refresh")
            }
        }
    }

    private func summary(for item: ArchiveLibrary.Item) -> String? {
        var parts: [String] = []

        if let inspection = item.inspection {
            parts.append(inspection.entryCountDescription)
        }

        if let size = item.byteSize {
            parts.append(size.formattedByteCount)
        }

        if let volumes = item.volumeCountDescription {
            parts.append(volumes)
        }

        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

#Preview {
    ZStack {
        GlassBackground()
        ExplorerHeader(viewModel: ExplorerViewModel.preview())
            .padding(24)
    }
    .frame(width: 980, height: 140)
    .preferredColorScheme(.dark)
}
