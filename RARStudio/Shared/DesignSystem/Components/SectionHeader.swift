import SwiftUI

/// Title and optional subtitle used above grouped content.
struct SectionHeader: View {
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(RARTheme.Typography.sectionTitle)
                .foregroundStyle(RARColor.textPrimary)

            if let subtitle {
                Text(subtitle)
                    .font(RARTheme.Typography.caption)
                    .foregroundStyle(RARColor.textTertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    ZStack {
        RARColor.background
        SectionHeader(title: "Statistics", subtitle: "This session")
            .padding(24)
    }
    .frame(width: 360, height: 140)
    .preferredColorScheme(.dark)
}
