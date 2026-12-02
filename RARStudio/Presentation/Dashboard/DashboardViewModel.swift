import Foundation
import Observation

/// State and actions for the dashboard screen.
///
/// Knows nothing about SwiftUI: archives are added through plain methods, which
/// keeps the model testable and ready for asynchronous extraction work.
@Observable
final class DashboardViewModel {
    private let picker: any ArchiveSelectionProviding
    private let importArchives: ImportArchivesUseCase

    private(set) var archives: [Archive] = []
    private(set) var isSelectingArchives = false

    init(
        picker: any ArchiveSelectionProviding,
        importArchives: ImportArchivesUseCase = ImportArchivesUseCase()
    ) {
        self.picker = picker
        self.importArchives = importArchives
    }

    /// Archives selected in this session; extraction counters stay at zero until
    /// the extraction engine exists.
    var statistics: ArchiveStatistics {
        ArchiveStatistics(totalArchives: archives.count)
    }

    /// Presents the native open panel and adds whatever the user selects.
    @MainActor
    func selectArchives() async {
        guard !isSelectingArchives else { return }

        isSelectingArchives = true
        defer { isSelectingArchives = false }

        let urls = await picker.selectArchives()
        guard !urls.isEmpty else { return }

        addArchives(at: urls)
    }

    /// Filters the given files with `ImportArchivesUseCase` and appends new archives.
    @MainActor
    func addArchives(at urls: [URL]) {
        let imported = importArchives(urls)

        let existingURLs = Set(archives.map(\.url))
        let newArchives = imported.filter { !existingURLs.contains($0.url) }

        guard !newArchives.isEmpty else { return }

        archives.append(contentsOf: newArchives)
        AppLog.importFlow.info("Added \(newArchives.count, privacy: .public) archive(s) to the session")
    }

    @MainActor
    func clearArchives() {
        archives.removeAll()
    }
}
