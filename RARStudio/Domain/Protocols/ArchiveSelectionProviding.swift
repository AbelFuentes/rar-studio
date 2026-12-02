import Foundation

/// Port for asking the user to pick archive files.
///
/// The presentation layer depends on this protocol only; the AppKit
/// `NSOpenPanel` implementation lives in the infrastructure layer.
protocol ArchiveSelectionProviding: Sendable {
    /// Presents the native open panel and returns the chosen file URLs.
    /// Returns an empty array when the user cancels.
    @MainActor
    func selectArchives() async -> [URL]
}
