import AppKit
import SwiftUI

/// Persistent navigation sidebar with brand header, destinations and build footer.
struct SidebarView: View {
    @Binding var selection: AppState.Destination

    var body: some View {
        VStack(alignment: .leading, spacing: RARTheme.Spacing.md) {
            brandHeader
                .padding(.horizontal, 6)

            Divider()
                .overlay(RARColor.stroke)

            navigationList

            Spacer(minLength: 0)

            footer
                .padding(.horizontal, 6)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, RARTheme.Spacing.md)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background { SidebarBackground() }
    }

    private var brandHeader: some View {
        HStack(spacing: RARTheme.Spacing.sm) {
            Image(nsImage: NSApplication.shared.applicationIconImage)
                .resizable()
                .frame(width: 32, height: 32)
                .shadow(color: RARColor.primary.opacity(0.45), radius: 8, x: 0, y: 3)

            VStack(alignment: .leading, spacing: 1) {
                Text("RAR Studio")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(RARColor.textPrimary)

                Text("Archive Utility")
                    .font(.system(size: 10.5, weight: .regular))
                    .foregroundStyle(RARColor.textTertiary)
            }
        }
    }

    private var navigationList: some View {
        VStack(spacing: 3) {
            ForEach(AppState.Destination.allCases) { destination in
                SidebarNavigationItem(
                    title: destination.title,
                    systemImage: destination.systemImage,
                    isSelected: selection == destination
                ) {
                    selection = destination
                }
                .accessibilityIdentifier("sidebar.\(destination.rawValue)")
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(RARColor.warning)
                .frame(width: 6, height: 6)

            Text("Foundation build · v0.1.0")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(RARColor.textTertiary)
        }
    }
}

/// Dark, slightly luminous backdrop for the sidebar column.
private struct SidebarBackground: View {
    var body: some View {
        ZStack {
            RARColor.backgroundElevated

            LinearGradient(
                colors: [RARColor.primary.opacity(0.14), .clear],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .ignoresSafeArea()
    }
}

#Preview {
    SidebarView(selection: .constant(.dashboard))
        .frame(width: RARTheme.Layout.sidebarWidth, height: 620)
        .preferredColorScheme(.dark)
}
