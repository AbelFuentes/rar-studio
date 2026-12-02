import SwiftUI

/// One row of the archive tree.
struct ArchiveEntryRow: View {
    let row: ArchiveTreeRow
    let isSelected: Bool
    let isSearchMatch: Bool
    let onToggle: () -> Void
    let onSelect: () -> Void

    @State private var isHovering = false

    var body: some View {
        HStack(spacing: 6) {
            Color.clear.frame(width: CGFloat(row.depth) * 14, height: 1)

            Group {
                if row.hasChildren {
                    Button(action: onToggle) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(RARColor.textTertiary)
                            .rotationEffect(.degrees(row.isExpanded ? 90 : 0))
                            .frame(width: 12, height: 12)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(row.isExpanded ? "Collapse folder" : "Expand folder")
                    .accessibilityLabel(row.isExpanded ? "Collapse folder" : "Expand folder")
                    .accessibilityIdentifier("tree.toggle.\(row.entry.path)")
                } else {
                    Color.clear.frame(width: 12, height: 12)
                }
            }

            Image(systemName: ArchiveEntryIcon.systemImage(for: row.entry))
                .font(.system(size: 12, weight: .regular))
                .foregroundStyle(ArchiveEntryIcon.tint(for: row.entry))
                .frame(width: 16)

            Text(row.entry.name)
                .font(RARTheme.Typography.body)
                .foregroundStyle(isSelected ? RARColor.textPrimary : (row.entry.isDirectory ? RARColor.textPrimary : RARColor.textSecondary))
                .lineLimit(1)
                .truncationMode(.middle)
                .help(row.entry.path)

            Spacer(minLength: RARTheme.Spacing.sm)

            if row.entry.isEncrypted {
                Image(systemName: "lock.fill")
                    .font(.system(size: 9))
                    .foregroundStyle(RARColor.warning)
                    .help("Encrypted entry")
            }

            if let size = row.entry.uncompressedSize, !row.entry.isDirectory {
                Text(size.formattedByteCount)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(RARColor.textTertiary)
                    .frame(minWidth: 56, alignment: .trailing)
            }
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 8)
        .background { background }
        .contentShape(Rectangle())
        .onTapGesture { onSelect() }
        .onHover { isHovering = $0 }
        .animation(.smooth(duration: 0.12), value: isHovering)
        .animation(.smooth(duration: 0.12), value: isSelected)
        // `.contain` keeps the disclosure chevron addressable while the row
        // itself remains a single selectable element.
        .accessibilityElement(children: .contain)
        .accessibilityLabel(row.entry.path)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityIdentifier("tree.row.\(row.entry.path)")
    }

    @ViewBuilder
    private var background: some View {
        let shape = RoundedRectangle(cornerRadius: 7, style: .continuous)
        if isSelected {
            shape.fill(RARColor.primary.opacity(0.26))
                .overlay { shape.strokeBorder(RARColor.primary.opacity(0.45), lineWidth: 1) }
        } else if isHovering {
            shape.fill(RARColor.surface)
        } else if isSearchMatch {
            shape.fill(RARColor.secondary.opacity(0.10))
        } else {
            Color.clear
        }
    }
}

#Preview {
    ZStack {
        RARColor.background
        VStack(spacing: 2) {
            ArchiveEntryRow(
                row: ArchiveTreeRow(
                    node: ArchiveTreeNode(
                        entry: ArchiveEntry(id: "d", path: "Documents", entryType: .directory),
                        children: []
                    ),
                    depth: 0,
                    isExpanded: true,
                    hasChildren: true
                ),
                isSelected: false,
                isSearchMatch: false,
                onToggle: {},
                onSelect: {}
            )
            ArchiveEntryRow(
                row: ArchiveTreeRow(
                    node: ArchiveTreeNode(
                        entry: ArchiveEntry(
                            id: "f",
                            path: "Documents/readme.txt",
                            entryType: .file,
                            uncompressedSize: 1240
                        ),
                        children: []
                    ),
                    depth: 1,
                    isExpanded: false,
                    hasChildren: false
                ),
                isSelected: true,
                isSearchMatch: false,
                onToggle: {},
                onSelect: {}
            )
        }
        .padding(20)
    }
    .frame(width: 520, height: 160)
    .preferredColorScheme(.dark)
}
