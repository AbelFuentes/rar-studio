import SwiftUI

/// Placeholder destination for application preferences.
struct SettingsView: View {
    var body: some View {
        PlaceholderScreen(
            title: "Settings",
            subtitle: "Configure extraction behaviour",
            systemImage: "gearshape",
            message: "Preferences for output locations, overwrite behaviour and the archive engine will be managed here.",
            plannedFeatures: [
                "Default extraction destination",
                "Overwrite and conflict handling",
                "Shared password management",
                "Engine paths for unar and lsar",
                "History retention"
            ],
            footnote: "Settings are read-only placeholders in this build; no preferences are stored yet."
        )
    }
}

#Preview {
    ZStack {
        GlassBackground()
        SettingsView()
    }
    .frame(width: 900, height: 620)
    .preferredColorScheme(.dark)
}
