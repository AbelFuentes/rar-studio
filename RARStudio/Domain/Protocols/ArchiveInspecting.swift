import Foundation

/// Port for reading an archive's listing without extracting it.
///
/// The domain owns the contract; `LSARArchiveInspector` provides the
/// implementation. Failures are expressed as `ArchiveInspectionError` so the
/// presentation layer never sees process or JSON details.
protocol ArchiveInspecting: Sendable {
    /// - Parameters:
    ///   - archive: the archive (its canonical first volume when multipart).
    ///   - password: optional password for header-encrypted archives.
    func inspect(_ archive: Archive, password: String?) async throws -> ArchiveInspection
}
