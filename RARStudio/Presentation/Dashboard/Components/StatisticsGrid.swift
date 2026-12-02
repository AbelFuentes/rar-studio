import SwiftUI

/// Three-up summary of archive and extraction counters.
struct StatisticsGrid: View {
    let statistics: ArchiveStatistics

    private let columns = [
        GridItem(.flexible(), spacing: RARTheme.Spacing.md),
        GridItem(.flexible(), spacing: RARTheme.Spacing.md),
        GridItem(.flexible(), spacing: RARTheme.Spacing.md)
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: RARTheme.Spacing.md) {
            StatisticCard(
                title: "Total archives",
                value: statistics.totalArchives,
                detail: "Selected this session",
                systemImage: "archivebox",
                tint: RARColor.primary
            )

            StatisticCard(
                title: "Completed extractions",
                value: statistics.completedExtractions,
                detail: "Engine not connected",
                systemImage: "checkmark.seal",
                tint: RARColor.success
            )

            StatisticCard(
                title: "Pending tasks",
                value: statistics.pendingTasks,
                detail: "Queue is empty",
                systemImage: "hourglass",
                tint: RARColor.warning
            )
        }
    }
}

private struct StatisticCard: View {
    let title: String
    let value: Int
    let detail: String
    let systemImage: String
    let tint: Color

    var body: some View {
        GlassPanel(padding: RARTheme.Spacing.md) {
            VStack(alignment: .leading, spacing: RARTheme.Spacing.sm) {
                HStack(spacing: RARTheme.Spacing.xs) {
                    Image(systemName: systemImage)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(tint)

                    Text(title)
                        .font(RARTheme.Typography.cardTitle)
                        .foregroundStyle(RARColor.textSecondary)
                }

                Text("\(value)")
                    .font(RARTheme.Typography.value)
                    .foregroundStyle(RARColor.textPrimary)
                    .contentTransition(.numericText())

                Text(detail)
                    .font(RARTheme.Typography.caption)
                    .foregroundStyle(RARColor.textTertiary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value). \(detail)")
    }
}

#Preview {
    ZStack {
        GlassBackground()
        StatisticsGrid(statistics: .empty)
            .padding(28)
    }
    .frame(width: 900, height: 240)
    .preferredColorScheme(.dark)
}
