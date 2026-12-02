import Foundation

/// Aggregated numbers shown on the dashboard.
///
/// Extraction counters are zero until the extraction engine exists; they are
/// part of the model now so the UI does not need to change later.
struct ArchiveStatistics: Equatable, Sendable {
    var totalArchives: Int = 0
    var completedExtractions: Int = 0
    var pendingTasks: Int = 0

    static let empty = ArchiveStatistics()
}
