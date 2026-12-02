import SwiftUI

/// Compact empty state used inside cards and panels.
struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: RARTheme.Spacing.sm) {
            Image(systemName: systemImage)
                .font(.system(size: 22, weight: .light))
                .foregroundStyle(RARColor.textTertiary)

            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(RARColor.textSecondary)

            Text(message)
                .font(RARTheme.Typography.caption)
                .foregroundStyle(RARColor.textTertiary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, RARTheme.Spacing.lg)
    }
}

#Preview {
    ZStack {
        RARColor.background
        EmptyStateView(
            systemImage: "clock.arrow.circlepath",
            title: "No extraction activity yet",
            message: "Extractions you run will appear here."
        )
        .padding(30)
    }
    .frame(width: 420, height: 220)
    .preferredColorScheme(.dark)
}
