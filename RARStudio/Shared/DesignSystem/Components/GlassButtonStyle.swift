import SwiftUI

/// Glass button style with hover and press feedback.
struct GlassButtonStyle: ButtonStyle {
    enum Prominence {
        case primary
        case secondary
    }

    var prominence: Prominence = .secondary

    func makeBody(configuration: Configuration) -> some View {
        GlassButtonBody(configuration: configuration, prominence: prominence)
    }
}

private struct GlassButtonBody: View {
    let configuration: ButtonStyle.Configuration
    let prominence: GlassButtonStyle.Prominence

    @State private var isHovering = false
    @Environment(\.isEnabled) private var isEnabled

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: RARTheme.Radius.control, style: .continuous)
    }

    var body: some View {
        configuration.label
            .font(RARTheme.Typography.button)
            .foregroundStyle(foreground)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background { shape.fill(background) }
            .overlay {
                shape.strokeBorder(borderColor, lineWidth: 1)
            }
            .clipShape(shape)
            .shadow(
                color: prominence == .primary ? RARColor.primary.opacity(0.40) : .clear,
                radius: 12,
                x: 0,
                y: 5
            )
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .opacity(isEnabled ? 1 : 0.5)
            .contentShape(shape)
            .onHover { isHovering = $0 }
            .animation(.smooth(duration: 0.16), value: isHovering)
            .animation(.smooth(duration: 0.16), value: configuration.isPressed)
    }

    private var foreground: Color {
        switch prominence {
        case .primary: .white
        case .secondary: RARColor.textPrimary
        }
    }

    private var background: AnyShapeStyle {
        switch prominence {
        case .primary:
            AnyShapeStyle(RARColor.primaryFill)
        case .secondary:
            AnyShapeStyle(isHovering ? RARColor.surfaceStrong : RARColor.surface)
        }
    }

    private var borderColor: Color {
        switch prominence {
        case .primary: Color.white.opacity(isHovering ? 0.35 : 0.20)
        case .secondary: isHovering ? RARColor.strokeStrong : RARColor.stroke
        }
    }
}

#Preview {
    ZStack {
        GlassBackground()
        HStack(spacing: 16) {
            Button("Import Archives") {}
                .buttonStyle(GlassButtonStyle(prominence: .primary))

            Button("Browse…") {}
                .buttonStyle(GlassButtonStyle())
        }
        .padding(40)
    }
    .frame(width: 520, height: 200)
    .preferredColorScheme(.dark)
}
