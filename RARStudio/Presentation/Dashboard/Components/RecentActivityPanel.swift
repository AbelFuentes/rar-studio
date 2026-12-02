import SwiftUI

/// Recent extraction activity. Empty until the extraction engine is implemented.
struct RecentActivityPanel: View {
    var body: some View {
        GlassCard(title: "Recent activity", subtitle: "Extraction history arrives in a later mission") {
            EmptyStateView(
                systemImage: "clock.arrow.circlepath",
                title: "No extraction activity yet",
                message: "Archives you extract will be listed here with their result and destination."
            )
        }
    }
}

#Preview {
    ZStack {
        GlassBackground()
        RecentActivityPanel()
            .padding(28)
    }
    .frame(width: 760, height: 300)
    .preferredColorScheme(.dark)
}
