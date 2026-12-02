import SwiftUI

/// Small glass toolbar button with hover feedback.
struct GlassIconButton: View {
    let systemImage: String
    let help: String
    var isEnabled: Bool = true
    let action: () -> Void

    @State private var isHovering = false

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(isEnabled ? RARColor.textSecondary : RARColor.textTertiary.opacity(0.6))
                .frame(width: 28, height: 26)
                .background {
                    shape.fill(isHovering && isEnabled ? RARColor.surfaceStrong : RARColor.surface)
                }
                .overlay { shape.strokeBorder(RARColor.stroke, lineWidth: 1) }
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .help(help)
        .onHover { isHovering = $0 }
        .animation(.smooth(duration: 0.15), value: isHovering)
        .accessibilityLabel(help)
    }
}

#Preview {
    ZStack {
        GlassBackground()
        HStack(spacing: 8) {
            GlassIconButton(systemImage: "arrow.clockwise", help: "Refresh") {}
            GlassIconButton(systemImage: "rectangle.expand.vertical", help: "Expand all") {}
            GlassIconButton(systemImage: "rectangle.compress.vertical", help: "Collapse all") {}
        }
        .padding(30)
    }
    .frame(width: 420, height: 160)
    .preferredColorScheme(.dark)
}
