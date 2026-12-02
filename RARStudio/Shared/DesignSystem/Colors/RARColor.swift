import SwiftUI

/// Centralized color tokens for RAR Studio.
///
/// Views must never hardcode literal colors; they use these tokens so the visual
/// identity can be adjusted in one place.
enum RARColor {
    // MARK: Surfaces

    /// Deep charcoal, near black, behind everything.
    static let background = Color(red: 0.043, green: 0.043, blue: 0.070)
    /// Slightly lifted background used by the sidebar column.
    static let backgroundElevated = Color(red: 0.070, green: 0.072, blue: 0.104)
    /// Translucent fill for glass panels.
    static let surface = Color.white.opacity(0.055)
    static let surfaceStrong = Color.white.opacity(0.09)

    // MARK: Brand

    /// Violet, the primary brand color.
    static let primary = Color(red: 0.553, green: 0.353, blue: 0.980)
    /// Electric blue, the secondary brand color.
    static let secondary = Color(red: 0.251, green: 0.600, blue: 1.000)
    /// Soft lavender accent for highlights and focus.
    static let accent = Color(red: 0.780, green: 0.700, blue: 1.000)

    // MARK: Semantic

    static let success = Color(red: 0.360, green: 0.840, blue: 0.540)
    static let warning = Color(red: 0.980, green: 0.750, blue: 0.320)
    static let error = Color(red: 0.980, green: 0.420, blue: 0.420)

    // MARK: Text

    static let textPrimary = Color.white.opacity(0.94)
    static let textSecondary = Color.white.opacity(0.62)
    static let textTertiary = Color.white.opacity(0.40)

    // MARK: Lines and shadows

    static let stroke = Color.white.opacity(0.10)
    static let strokeStrong = Color.white.opacity(0.18)
    static let shadow = Color.black.opacity(0.40)

    // MARK: Gradients

    static let brandGradient = LinearGradient(
        colors: [primary, secondary],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let primaryFill = LinearGradient(
        colors: [
            Color(red: 0.600, green: 0.400, blue: 1.000),
            Color(red: 0.440, green: 0.290, blue: 0.930)
        ],
        startPoint: .top,
        endPoint: .bottom
    )
}
