import SwiftUI

/// Right column: metadata for the selected entry.
struct EntryDetailsPanel: View {
    let viewModel: ExplorerViewModel

    var body: some View {
        GlassPanel(padding: 12) {
            VStack(alignment: .leading, spacing: RARTheme.Spacing.md) {
                SectionHeader(title: "Details", subtitle: viewModel.selectedEntry == nil ? "No entry selected" : nil)

                if let entry = viewModel.selectedEntry {
                    details(for: entry)
                } else {
                    EmptyStateView(
                        systemImage: "sidebar.right",
                        title: "Nothing selected",
                        message: "Select a file or folder to see its archived metadata."
                    )
                }

                Spacer(minLength: 0)
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
    }

    private func details(for entry: ArchiveEntry) -> some View {
        VStack(alignment: .leading, spacing: RARTheme.Spacing.md) {
            HStack(spacing: RARTheme.Spacing.sm) {
                Image(systemName: ArchiveEntryIcon.systemImage(for: entry))
                    .font(.system(size: 20, weight: .light))
                    .foregroundStyle(ArchiveEntryIcon.tint(for: entry))
                    .frame(width: 34, height: 34)
                    .glassSurface(cornerRadius: 10, shadowRadius: 6)

                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.name)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(RARColor.textPrimary)
                        .lineLimit(2)
                        .truncationMode(.middle)
                        .textSelection(.enabled)

                    Text(entry.entryType.displayName)
                        .font(RARTheme.Typography.caption)
                        .foregroundStyle(RARColor.textTertiary)
                }
            }

            Divider().overlay(RARColor.stroke)

            VStack(alignment: .leading, spacing: RARTheme.Spacing.sm) {
                detailRow("Path", entry.path, monospaced: true)
                detailRow("Size", sizeText(for: entry))
                detailRow("Compressed", compressedText(for: entry))
                detailRow("Modified", dateText(for: entry))
                detailRow("Encrypted", entry.isEncrypted ? "Yes" : "No")
                detailRow("Archive", viewModel.selectedItem?.name)
            }

            Spacer(minLength: 0)
        }
        .accessibilityIdentifier("explorer.details")
    }

    private func detailRow(_ label: String, _ value: String?, monospaced: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(.system(size: 9, weight: .semibold))
                .tracking(0.6)
                .foregroundStyle(RARColor.textTertiary)

            Text(value ?? "—")
                .font(monospaced ? RARTheme.Typography.mono : RARTheme.Typography.body)
                .foregroundStyle(value == nil ? RARColor.textTertiary : RARColor.textPrimary)
                .lineLimit(3)
                .truncationMode(.middle)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sizeText(for entry: ArchiveEntry) -> String? {
        guard !entry.isDirectory else { return nil }
        return entry.uncompressedSize.map(\.formattedByteCount)
    }

    private func compressedText(for entry: ArchiveEntry) -> String? {
        guard !entry.isDirectory, let compressed = entry.compressedSize else { return nil }
        return compressed.formattedByteCount
    }

    private func dateText(for entry: ArchiveEntry) -> String? {
        entry.modificationDate?.formatted(date: .abbreviated, time: .shortened)
    }
}

#Preview {
    ZStack {
        GlassBackground()
        EntryDetailsPanel(viewModel: ExplorerViewModel.preview())
            .frame(width: 244, height: 480)
            .padding(24)
    }
    .frame(width: 320, height: 540)
    .preferredColorScheme(.dark)
}
