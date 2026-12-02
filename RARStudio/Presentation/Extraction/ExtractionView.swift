import SwiftUI

/// Placeholder destination for the extraction queue.
struct ExtractionView: View {
    var body: some View {
        PlaceholderScreen(
            title: "Extraction Queue",
            subtitle: "Run and monitor extractions",
            systemImage: "arrow.down.circle",
            message: "Queued archives will appear here with per-archive and global progress, and can be cancelled while running.",
            plannedFeatures: [
                "Batch extraction queue",
                "Individual and global progress indicators",
                "Custom output folder and filenames",
                "Cancellation and error reporting",
                "One password shared across multiple archives"
            ],
            footnote: "No extraction engine is connected in this build, so this screen performs no work."
        )
    }
}

#Preview {
    ZStack {
        GlassBackground()
        ExtractionView()
    }
    .frame(width: 900, height: 620)
    .preferredColorScheme(.dark)
}
