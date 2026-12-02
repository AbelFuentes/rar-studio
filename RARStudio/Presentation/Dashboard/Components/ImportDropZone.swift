import SwiftUI

/// Drag-and-drop import surface.
///
/// Accepts file URLs dropped from Finder and hands them to the caller. No
/// archive decoding happens here; parsing arrives with the archive engine.
struct ImportDropZone: View {
    let isImporting: Bool
    let onBrowse: () -> Void
    let onDropFiles: ([URL]) -> Void

    @State private var isTargeted = false

    private let shape = RoundedRectangle(cornerRadius: RARTheme.Radius.surface, style: .continuous)

    var body: some View {
        VStack(spacing: RARTheme.Spacing.sm) {
            Image(systemName: isTargeted ? "arrow.down.doc" : "archivebox")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(isTargeted ? RARColor.accent : RARColor.textSecondary)
                .frame(width: 62, height: 62)
                .glassSurface(cornerRadius: 18, isHighlighted: isTargeted, shadowRadius: 8)
                .padding(.bottom, RARTheme.Spacing.xs)

            Text("Drop your RAR archives here")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(RARColor.textPrimary)

            Text("Or browse files from your Mac.")
                .font(RARTheme.Typography.body)
                .foregroundStyle(RARColor.textTertiary)

            Button("Browse…", action: onBrowse)
                .buttonStyle(GlassButtonStyle())
                .disabled(isImporting)
                .padding(.top, RARTheme.Spacing.xs)
                .accessibilityIdentifier("dashboard.browse")
        }
        .padding(.vertical, 38)
        .frame(maxWidth: .infinity)
        .background {
            shape.fill(RARColor.surface.opacity(isTargeted ? 1.6 : 1))
        }
        .background(.ultraThinMaterial, in: shape)
        .overlay {
            shape.strokeBorder(
                isTargeted ? RARColor.accent.opacity(0.75) : RARColor.strokeStrong.opacity(0.7),
                style: StrokeStyle(lineWidth: 1.5, dash: isTargeted ? [] : [7, 6])
            )
        }
        .clipShape(shape)
        .dropDestination(for: URL.self) { urls, _ in
            let fileURLs = urls.filter(\.isFileURL)
            guard !fileURLs.isEmpty else { return false }
            onDropFiles(fileURLs)
            return true
        } isTargeted: { isTargeted = $0 }
        .animation(.smooth(duration: 0.2), value: isTargeted)
    }
}

#Preview {
    ZStack {
        GlassBackground()
        ImportDropZone(isImporting: false, onBrowse: {}, onDropFiles: { _ in })
            .padding(40)
    }
    .frame(width: 820, height: 400)
    .preferredColorScheme(.dark)
}
