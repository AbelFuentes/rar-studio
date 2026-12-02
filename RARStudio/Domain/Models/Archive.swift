import Foundation

/// A RAR archive selected by the user.
///
/// Purely a value type: it carries no filesystem session or UI state, so it can
/// travel between layers and be produced by tests without touching disk.
struct Archive: Identifiable, Hashable, Sendable {
    let id: UUID
    let url: URL

    init(id: UUID = UUID(), url: URL) {
        self.id = id
        self.url = url
    }

    var displayName: String {
        url.displayFileName
    }

    /// `true` when the archive is one volume of a multipart set (e.g. `.part1.rar`).
    var isMultipartVolume: Bool {
        displayName.range(of: #"\.part\d+\.rar$"#, options: [.regularExpression, .caseInsensitive]) != nil
    }
}
