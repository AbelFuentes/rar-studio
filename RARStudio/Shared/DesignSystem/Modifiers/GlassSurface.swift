import SwiftUI

/// Applies the glass surface treatment used by panels, cards and controls.
///
/// On macOS 26 and later the native Liquid Glass effect is used; older systems
/// fall back to a native `ultraThinMaterial` layer with a hairline border.
struct GlassSurface: ViewModifier {
    var cornerRadius: CGFloat = RARTheme.Radius.card
    var isHighlighted: Bool = false
    var shadowRadius: CGFloat = 18

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    private var borderColor: Color {
        isHighlighted ? RARColor.accent.opacity(0.55) : RARColor.stroke
    }

    @ViewBuilder
    func body(content: Content) -> some View {
        let base = content
            .background { shape.fill(RARColor.surface) }
            .overlay {
                shape.strokeBorder(borderColor, lineWidth: 1)
            }
            .clipShape(shape)
            .shadow(color: RARColor.shadow, radius: shadowRadius, x: 0, y: 8)

        if #available(macOS 26.0, *) {
            base.glassEffect(.regular, in: shape)
        } else {
            base.background(.ultraThinMaterial, in: shape)
        }
    }
}

extension View {
    /// Wraps the view in the application's glass surface treatment.
    func glassSurface(
        cornerRadius: CGFloat = RARTheme.Radius.card,
        isHighlighted: Bool = false,
        shadowRadius: CGFloat = 18
    ) -> some View {
        modifier(GlassSurface(cornerRadius: cornerRadius, isHighlighted: isHighlighted, shadowRadius: shadowRadius))
    }
}
