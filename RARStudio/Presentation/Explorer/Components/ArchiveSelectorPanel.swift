import SwiftUI

/// Left column: every imported archive with status, size and volume count.
struct ArchiveSelectorPanel: View {
    let viewModel: ExplorerViewModel

    var body: some View {
        GlassPanel(padding: 12) {
            VStack(alignment: .leading, spacing: RARTheme.Spacing.sm) {
                SectionHeader(
                    title: "Archives",
                    subtitle: viewModel.items.isEmpty ? "Nothing imported" : "\(viewModel.items.count) imported"
                )

                if viewModel.items.isEmpty {
                    EmptyStateView(
                        systemImage: "archivebox",
                        title: "No archives yet",
                        message: "Import RAR archives from the Dashboard to inspect them here."
                    )
                } else {
                    ScrollView {
                        LazyVStack(spacing: 4) {
                            ForEach(viewModel.items) { item in
                                row(for: item)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
    }

    private func row(for item: ArchiveLibrary.Item) -> some View {
        let isSelected = item.id == viewModel.selectedItemID
        let shape = RoundedRectangle(cornerRadius: 9, style: .continuous)

        return Button {
            viewModel.select(itemID: item.id)
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 5) {
                    Image(systemName: item.role == .recoveryVolume ? "arrow.triangle.2.circlepath" : "archivebox")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(isSelected ? RARColor.accent : RARColor.textTertiary)

                    Text(item.name)
                        .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                        .foregroundStyle(isSelected ? RARColor.textPrimary : RARColor.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    Spacer(minLength: 0)
                }

                HStack(spacing: 6) {
                    Text(detailLine(for: item))
                        .font(.system(size: 10))
                        .foregroundStyle(RARColor.textTertiary)
                        .lineLimit(1)

                    Spacer(minLength: 0)

                    statusIndicator(for: item)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                shape.fill(isSelected ? RARColor.primary.opacity(0.22) : RARColor.surface.opacity(0.6))
            }
            .overlay {
                shape.strokeBorder(isSelected ? RARColor.primary.opacity(0.45) : RARColor.stroke.opacity(0.6), lineWidth: 1)
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("explorer.archive.\(item.name)")
        .help(item.archive.url.path)
    }

    @ViewBuilder
    private func statusIndicator(for item: ArchiveLibrary.Item) -> some View {
        switch item.status {
        case .inspecting:
            ProgressView()
                .controlSize(.mini)
        case .inspected:
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 10))
                .foregroundStyle(RARColor.success)
                .help("Inspected")
        case .passwordRequired:
            Image(systemName: "lock.fill")
                .font(.system(size: 9))
                .foregroundStyle(RARColor.warning)
                .help("Password required")
        case .failed, .unsupported:
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 9))
                .foregroundStyle(RARColor.error)
                .help(item.status.title)
        case .notInspected:
            Circle()
                .fill(RARColor.textTertiary.opacity(0.6))
                .frame(width: 6, height: 6)
                .help("Not inspected")
        }
    }

    private func detailLine(for item: ArchiveLibrary.Item) -> String {
        var parts: [String] = []

        if let size = item.byteSize {
            parts.append(size.formattedByteCount)
        }

        if item.isMultipart {
            parts.append("\(item.volumes.count) volumes")
        }

        if let inspection = item.inspection {
            parts.append("\(inspection.entries.count) entries")
        } else if !item.missingVolumes.isEmpty {
            parts.append("missing volumes")
        }

        return parts.isEmpty ? "—" : parts.joined(separator: " · ")
    }
}

#Preview {
    ZStack {
        GlassBackground()
        ArchiveSelectorPanel(viewModel: ExplorerViewModel.preview())
            .frame(width: 226, height: 480)
            .padding(24)
    }
    .frame(width: 320, height: 540)
    .preferredColorScheme(.dark)
}
