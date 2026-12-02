import SwiftUI

/// Archives added in the current session.
///
/// This is transient UI state: nothing is read from or written to the archives,
/// and the files are not persisted between launches.
struct SessionArchivesCard: View {
    let archives: [Archive]

    var body: some View {
        GlassCard(
            title: "Archives in this session",
            subtitle: "\(archives.count) file\(archives.count == 1 ? "" : "s") ready for a future extraction"
        ) {
            VStack(spacing: 0) {
                ForEach(Array(archives.enumerated()), id: \.element.id) { index, archive in
                    if index > 0 {
                        Divider().overlay(RARColor.stroke)
                    }

                    row(for: archive)
                }
            }
        }
    }

    private func row(for archive: Archive) -> some View {
        HStack(spacing: RARTheme.Spacing.sm) {
            Image(systemName: "doc.zipper")
                .font(.system(size: 13, weight: .regular))
                .foregroundStyle(RARColor.accent)
                .frame(width: 20)

            Text(archive.displayName)
                .font(RARTheme.Typography.mono)
                .foregroundStyle(RARColor.textPrimary)
                .lineLimit(1)
                .truncationMode(.middle)

            Spacer(minLength: RARTheme.Spacing.sm)

            if archive.isMultipartVolume {
                Text("MULTIPART")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(RARColor.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background { Capsule().fill(RARColor.secondary.opacity(0.16)) }
            }

            Text("Not extracted")
                .font(RARTheme.Typography.caption)
                .foregroundStyle(RARColor.textTertiary)
        }
        .padding(.vertical, RARTheme.Spacing.xs)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    ZStack {
        GlassBackground()
        SessionArchivesCard(archives: [
            Archive(url: URL(fileURLWithPath: "/Users/example/Downloads/Photos.rar")),
            Archive(url: URL(fileURLWithPath: "/Users/example/Downloads/Backup.part1.rar"))
        ])
        .padding(28)
    }
    .frame(width: 760, height: 320)
    .preferredColorScheme(.dark)
}
