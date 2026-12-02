import SwiftUI

/// Base glass container: padded content on a translucent surface.
struct GlassPanel<Content: View>: View {
    private let padding: CGFloat
    private let cornerRadius: CGFloat
    private let content: Content

    init(
        padding: CGFloat = RARTheme.Spacing.md,
        cornerRadius: CGFloat = RARTheme.Radius.card,
        @ViewBuilder content: () -> Content
    ) {
        self.padding = padding
        self.cornerRadius = cornerRadius
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassSurface(cornerRadius: cornerRadius)
    }
}

#Preview {
    ZStack {
        GlassBackground()
        GlassPanel {
            Text("Glass panel")
                .foregroundStyle(RARColor.textPrimary)
        }
        .padding(40)
    }
    .frame(width: 500, height: 260)
    .preferredColorScheme(.dark)
}
