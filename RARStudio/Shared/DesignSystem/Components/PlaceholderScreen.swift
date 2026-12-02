import SwiftUI

/// Shared layout for destinations that are not implemented yet.
///
/// It deliberately states what is planned, so no screen implies working
/// archive-processing functionality that does not exist.
struct PlaceholderScreen: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let message: String
    let plannedFeatures: [String]
    let footnote: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RARTheme.Spacing.lg) {
                header

                GlassCard(title: "Planned capabilities") {
                    VStack(alignment: .leading, spacing: RARTheme.Spacing.sm) {
                        ForEach(plannedFeatures, id: \.self) { feature in
                            HStack(alignment: .firstTextBaseline, spacing: RARTheme.Spacing.sm) {
                                Image(systemName: "circle.dashed")
                                    .font(.system(size: 10, weight: .regular))
                                    .foregroundStyle(RARColor.textTertiary)

                                Text(feature)
                                    .font(RARTheme.Typography.body)
                                    .foregroundStyle(RARColor.textSecondary)
                            }
                        }
                    }
                }

                Text(footnote)
                    .font(RARTheme.Typography.caption)
                    .foregroundStyle(RARColor.textTertiary)
            }
            .padding(RARTheme.Layout.screenPadding)
            .frame(maxWidth: RARTheme.Layout.contentWidth, alignment: .leading)
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: RARTheme.Spacing.md) {
            Image(systemName: systemImage)
                .font(.system(size: 20, weight: .light))
                .foregroundStyle(RARColor.accent)
                .frame(width: 46, height: 46)
                .glassSurface(cornerRadius: 14, shadowRadius: 8)

            VStack(alignment: .leading, spacing: RARTheme.Spacing.xs) {
                HStack(spacing: RARTheme.Spacing.sm) {
                    Text(title)
                        .font(RARTheme.Typography.screenTitle)
                        .foregroundStyle(RARColor.textPrimary)

                    statusBadge
                }

                Text(subtitle)
                    .font(RARTheme.Typography.screenSubtitle)
                    .foregroundStyle(RARColor.textSecondary)

                Text(message)
                    .font(RARTheme.Typography.body)
                    .foregroundStyle(RARColor.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, RARTheme.Spacing.xs)
            }
        }
    }

    private var statusBadge: some View {
        Text("PLANNED")
            .font(.system(size: 9, weight: .bold))
            .tracking(0.8)
            .foregroundStyle(RARColor.warning)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background {
                Capsule().fill(RARColor.warning.opacity(0.14))
            }
            .overlay {
                Capsule().strokeBorder(RARColor.warning.opacity(0.35), lineWidth: 1)
            }
            .offset(y: 2)
    }
}

#Preview {
    ZStack {
        GlassBackground()
        PlaceholderScreen(
            title: "Archive Explorer",
            subtitle: "Inspect archive contents",
            systemImage: "archivebox",
            message: "Browse the folder tree of an archive without extracting it.",
            plannedFeatures: ["Tree visualization", "Selective extraction"],
            footnote: "This screen is part of the visual shell only."
        )
    }
    .frame(width: 900, height: 620)
    .preferredColorScheme(.dark)
}
