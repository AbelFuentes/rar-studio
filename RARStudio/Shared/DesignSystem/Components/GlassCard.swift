import SwiftUI

/// Glass panel with an optional title and subtitle.
struct GlassCard<Content: View>: View {
    private let title: String?
    private let subtitle: String?
    private let content: Content

    init(
        title: String? = nil,
        subtitle: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        GlassPanel(padding: 18) {
            VStack(alignment: .leading, spacing: RARTheme.Spacing.md) {
                if let title {
                    SectionHeader(title: title, subtitle: subtitle)
                }

                content
            }
        }
    }
}

#Preview {
    ZStack {
        GlassBackground()
        GlassCard(title: "Recent activity", subtitle: "Nothing to show yet") {
            Text("Card body")
                .font(RARTheme.Typography.body)
                .foregroundStyle(RARColor.textSecondary)
        }
        .padding(40)
    }
    .frame(width: 560, height: 280)
    .preferredColorScheme(.dark)
}
