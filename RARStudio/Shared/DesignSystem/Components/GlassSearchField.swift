import SwiftUI

/// Rounded glass search field matching the app's surface treatment.
struct GlassSearchField: View {
    @Binding var text: String
    var placeholder: String = "Search"
    var width: CGFloat = 210
    var accessibilityIdentifier: String?

    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(RARColor.textTertiary)

            TextField(placeholder, text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: 12))
                .foregroundStyle(RARColor.textPrimary)
                .focused($isFocused)
                .accessibilityIdentifier(accessibilityIdentifier ?? "")

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(RARColor.textTertiary)
                }
                .buttonStyle(.plain)
                .help("Clear search")
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .frame(width: width)
        .background { Capsule().fill(RARColor.surface) }
        .overlay {
            Capsule().strokeBorder(
                isFocused ? RARColor.accent.opacity(0.55) : RARColor.stroke,
                lineWidth: 1
            )
        }
        .animation(.smooth(duration: 0.15), value: isFocused)
    }
}

#Preview {
    ZStack {
        GlassBackground()
        GlassSearchField(text: .constant(""), placeholder: "Search entries")
            .padding(30)
    }
    .frame(width: 360, height: 140)
    .preferredColorScheme(.dark)
}
