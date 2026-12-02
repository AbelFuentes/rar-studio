import SwiftUI

/// Layout, radius and typography tokens shared by every screen.
enum RARTheme {
    enum Spacing {
        static let xs: CGFloat = 6
        static let sm: CGFloat = 10
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 44
    }

    enum Radius {
        static let control: CGFloat = 10
        static let panel: CGFloat = 16
        static let card: CGFloat = 18
        static let surface: CGFloat = 22
    }

    enum Layout {
        static let sidebarMinWidth: CGFloat = 220
        static let sidebarWidth: CGFloat = 236
        static let sidebarMaxWidth: CGFloat = 300
        static let contentWidth: CGFloat = 1040
        static let screenPadding: CGFloat = 28
    }

    enum Typography {
        static let screenTitle = Font.system(size: 28, weight: .semibold)
        static let screenSubtitle = Font.system(size: 13.5, weight: .regular)
        static let sectionTitle = Font.system(size: 15, weight: .semibold)
        static let cardTitle = Font.system(size: 11, weight: .semibold)
        static let body = Font.system(size: 13, weight: .regular)
        static let caption = Font.system(size: 11.5, weight: .regular)
        static let value = Font.system(size: 26, weight: .semibold, design: .rounded)
        static let button = Font.system(size: 13, weight: .semibold)
        static let mono = Font.system(size: 11.5, weight: .medium, design: .monospaced)
    }
}
