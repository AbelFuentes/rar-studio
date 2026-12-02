import SwiftUI

/// Archives added in the current session with their inspection status.
struct SessionArchivesCard: View {
    let items: [ArchiveLibrary.Item]
    let onOpen: (UUID) -> Void

    var body: some View {
        GlassCard(
            title: "Archives in this session",
            subtitle: "\(items.count) file\(items.count == 1 ? "" : "s") · inspected with lsar, never extracted"
        ) {
            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    if index > 0 {
                        Divider().overlay(RARColor.stroke)
                    }

                    row(for: item)
                }
            }
        }
    }

    private func row(for item: ArchiveLibrary.Item) -> some View {
        HStack(spacing: RARTheme.Spacing.sm) {
            Image(systemName: "doc.zipper")
                .font(.system(size: 13, weight: .regular))
                .foregroundStyle(RARColor.accent)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(RARTheme.Typography.mono)
                    .foregroundStyle(RARColor.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.middle)

                HStack(spacing: RARTheme.Spacing.xs) {
                    if let size = item.byteSize {
                        Text(size.formattedByteCount)
                            .font(RARTheme.Typography.caption)
                            .foregroundStyle(RARColor.textTertiary)
                    }

                    if item.isMultipart {
                        Text("MULTIPART · \(item.volumes.count) VOLUMES")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(0.5)
                            .foregroundStyle(RARColor.secondary)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background { Capsule().fill(RARColor.secondary.opacity(0.16)) }
                    }

                    if let inspection = item.inspection {
                        Text("\(inspection.entries.count) entries")
                            .font(RARTheme.Typography.caption)
                            .foregroundStyle(RARColor.textTertiary)
                    }
                }
            }

            Spacer(minLength: RARTheme.Spacing.sm)

            InspectionStatusBadge(status: item.status)

            Button {
                onOpen(item.id)
            } label: {
                Image(systemName: "chevron.right.circle")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundStyle(RARColor.textSecondary)
            }
            .buttonStyle(.plain)
            .help("Open in Archive Explorer")
            .accessibilityIdentifier("session.open.\(item.name)")
            .accessibilityLabel("Open \(item.name) in Archive Explorer")
        }
        .padding(.vertical, RARTheme.Spacing.xs)
        .accessibilityElement(children: .contain)
    }
}

#Preview {
    ZStack {
        GlassBackground()
        SessionArchivesCard(
            items: [
                ArchiveLibrary.Item(
                    id: UUID(),
                    archive: Archive(url: URL(fileURLWithPath: "/Users/example/Downloads/Photos.rar")),
                    name: "Photos.rar",
                    role: .singleArchive,
                    volumes: [URL(fileURLWithPath: "/Users/example/Downloads/Photos.rar")],
                    missingVolumes: [],
                    byteSize: 12_400_000,
                    status: .inspected,
                    inspection: nil,
                    lastInspectedAt: Date()
                )
            ],
            onOpen: { _ in }
        )
        .padding(28)
    }
    .frame(width: 760, height: 240)
    .preferredColorScheme(.dark)
}
