import Foundation
import Observation

/// Scene-level state shared by the whole window.
///
/// Owns the archive library (imports + inspections) and the long-lived view
/// models, so state survives navigation between destinations.
@MainActor
@Observable
final class AppState {
    /// Every destination reachable from the sidebar.
    enum Destination: String, CaseIterable, Identifiable, Hashable {
        case dashboard
        case explorer
        case extraction
        case history
        case settings

        var id: String { rawValue }

        var title: String {
            switch self {
            case .dashboard: "Dashboard"
            case .explorer: "Archive Explorer"
            case .extraction: "Extraction Queue"
            case .history: "History"
            case .settings: "Settings"
            }
        }

        var systemImage: String {
            switch self {
            case .dashboard: "square.grid.2x2"
            case .explorer: "archivebox"
            case .extraction: "arrow.down.circle"
            case .history: "clock.arrow.circlepath"
            case .settings: "gearshape"
            }
        }
    }

    let dependencies: AppDependencies
    let library: ArchiveLibrary

    /// Long-lived dashboard model; keeps imported archives when the user navigates away.
    let dashboard: DashboardViewModel
    let explorer: ExplorerViewModel

    var destination: Destination = .dashboard

    init(dependencies: AppDependencies = .live) {
        self.dependencies = dependencies

        let library = ArchiveLibrary(inspector: dependencies.archiveInspector)
        self.library = library
        self.dashboard = DashboardViewModel(
            picker: dependencies.archivePicker,
            importArchives: dependencies.importArchives,
            library: library
        )
        self.explorer = ExplorerViewModel(library: library)
    }

    func navigate(to destination: Destination) {
        self.destination = destination
    }

    /// Selects an archive in the explorer and switches to it.
    func openInExplorer(itemID: UUID) {
        explorer.select(itemID: itemID)
        destination = .explorer
    }

    #if DEBUG
    /// UI-test hook: imports archives passed at launch so the explorer can be
    /// exercised without driving a native open panel. Never active in Release.
    func loadLaunchArchivesIfRequested() {
        guard let raw = ProcessInfo.processInfo.environment["RARSTUDIO_UITEST_ARCHIVES"],
              !raw.isEmpty else { return }

        let urls = raw
            .split(separator: "\n")
            .map { URL(fileURLWithPath: String($0)) }
        dashboard.addArchives(at: urls)
    }
    #endif
}
