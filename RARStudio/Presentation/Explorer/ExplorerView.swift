import SwiftUI

/// Placeholder destination for archive inspection.
struct ExplorerView: View {
    var body: some View {
        PlaceholderScreen(
            title: "Archive Explorer",
            subtitle: "Inspect archive contents without extracting",
            systemImage: "archivebox",
            message: "Open an archive to browse its folder tree, preview entries and choose individual files to extract.",
            plannedFeatures: [
                "Tree visualization of archive contents",
                "Selective extraction of files and folders",
                "Multipart RAR detection and handling",
                "Password-protected archive support"
            ],
            footnote: "Archive inspection will be built on the unar and lsar command-line tools in a later mission. Nothing is read from disk yet."
        )
    }
}

#Preview {
    ZStack {
        GlassBackground()
        ExplorerView()
    }
    .frame(width: 900, height: 620)
    .preferredColorScheme(.dark)
}
