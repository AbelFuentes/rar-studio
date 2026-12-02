import Foundation
import Observation

/// State and actions for the dashboard screen.
///
/// Archives live in the shared `ArchiveLibrary`; this model only handles the
/// import workflow and exposes the session counters.
@MainActor
@Observable
final class DashboardViewModel {
    private let picker: any ArchiveSelectionProviding
    private let importArchives: ImportArchivesUseCase
    let library: ArchiveLibrary

    private(set) var isSelectingArchives = false

    init(
        picker: any ArchiveSelectionProviding,
        importArchives: ImportArchivesUseCase = ImportArchivesUseCase(),
        library: ArchiveLibrary
    ) {
        self.picker = picker
        self.importArchives = importArchives
        self.library = library
    }

    var items: [ArchiveLibrary.Item] { library.items }

    var archives: [Archive] { library.items.map(\.archive) }

    var statistics: ArchiveStatistics {
        ArchiveStatistics(totalArchives: library.items.count)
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

    /// Filters the given files with `ImportArchivesUseCase` and adds them to the session.
    @MainActor
    func addArchives(at urls: [URL]) {
        let imported = importArchives(urls)
        guard !imported.isEmpty else { return }

        let added = library.add(imported)
        AppLog.importFlow.info("Added \(added.count, privacy: .public) archive item(s) to the session")
    }

    @MainActor
    func clearArchives() {
        library.removeAll()
    }
}
