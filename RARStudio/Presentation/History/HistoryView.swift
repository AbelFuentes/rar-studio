import SwiftUI

/// Placeholder destination for extraction history.
struct HistoryView: View {
    var body: some View {
        PlaceholderScreen(
            title: "History",
            subtitle: "Review past extractions",
            systemImage: "clock.arrow.circlepath",
            message: "A record of every extraction, including its source archive, destination, duration and result.",
            plannedFeatures: [
                "Chronological extraction history",
                "Filter by archive name or status",
                "Reveal extracted files in Finder",
                "Persisted history between launches"
            ],
            footnote: "History is empty because nothing has been extracted, and no persistence layer exists yet."
        )
    }
}

#Preview {
    ZStack {
        GlassBackground()
        HistoryView()
    }
    .frame(width: 900, height: 620)
    .preferredColorScheme(.dark)
}
