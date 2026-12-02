import Foundation

/// Composition root for the application's services.
///
/// Dependencies are plain values injected at construction time, which keeps the
/// presentation layer free of concrete infrastructure types and makes the view
/// models easy to test with fakes.
struct AppDependencies: Sendable {
    let archivePicker: any ArchiveSelectionProviding
    let importArchives: ImportArchivesUseCase
    let archiveInspector: any ArchiveInspecting

    static let live = AppDependencies(
        archivePicker: OpenPanelArchivePicker(),
        importArchives: ImportArchivesUseCase(),
        archiveInspector: LSARArchiveInspector()
    )
}
