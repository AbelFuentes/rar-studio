import Foundation
import Observation

/// Scene-level state shared by the whole window.
///
/// Holds navigation and owns the dashboard view model so its state survives
/// navigation between destinations. Nothing here is a global singleton.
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

    /// Long-lived dashboard model; keeps imported archives when the user navigates away.
    let dashboard: DashboardViewModel

    var destination: Destination = .dashboard

    init(dependencies: AppDependencies = .live) {
        self.dependencies = dependencies
        self.dashboard = DashboardViewModel(
            picker: dependencies.archivePicker,
            importArchives: dependencies.importArchives
        )
    }

    func navigate(to destination: Destination) {
        self.destination = destination
    }
}
