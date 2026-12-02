import SwiftUI

/// Single row of the sidebar navigation list.
struct SidebarNavigationItem: View {
    let title: String
    let systemImage: String
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovering = false

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 9, style: .continuous)
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: RARTheme.Spacing.sm) {
                Image(systemName: systemImage)
                    .font(.system(size: 12.5, weight: .medium))
                    .frame(width: 18, alignment: .center)
                    .foregroundStyle(iconColor)

                Text(title)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(textColor)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background {
                shape.fill(backgroundColor)
            }
            .overlay {
                shape.strokeBorder(borderColor, lineWidth: 1)
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .animation(.smooth(duration: 0.16), value: isHovering)
        .animation(.smooth(duration: 0.16), value: isSelected)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private var backgroundColor: Color {
        if isSelected { return RARColor.primary.opacity(0.26) }
        return isHovering ? RARColor.surface : .clear
    }

    private var borderColor: Color {
        isSelected ? RARColor.primary.opacity(0.45) : .clear
    }

    private var iconColor: Color {
        if isSelected { return RARColor.accent }
        return isHovering ? RARColor.textSecondary : RARColor.textTertiary
    }

    private var textColor: Color {
        isSelected || isHovering ? RARColor.textPrimary : RARColor.textSecondary
    }
}

#Preview {
    ZStack {
        RARColor.backgroundElevated
        VStack(spacing: 3) {
            SidebarNavigationItem(title: "Dashboard", systemImage: "square.grid.2x2", isSelected: true) {}
            SidebarNavigationItem(title: "Archive Explorer", systemImage: "archivebox", isSelected: false) {}
        }
        .padding(12)
    }
    .frame(width: 240, height: 180)
    .preferredColorScheme(.dark)
}
