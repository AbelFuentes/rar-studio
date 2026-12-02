import AppKit
import UniformTypeIdentifiers

/// `NSOpenPanel`-backed implementation of `ArchiveSelectionProviding`.
///
/// The panel runs inside the app sandbox with only user-selected read/write
/// access, so no broad filesystem entitlement is needed.
struct OpenPanelArchivePicker: ArchiveSelectionProviding {
    @MainActor
    func selectArchives() async -> [URL] {
        let panel = NSOpenPanel()
        panel.title = "Import Archives"
        panel.message = "Choose one or more RAR archives to add to RAR Studio."
        panel.prompt = "Import"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.resolvesAliases = true
        panel.allowedContentTypes = Self.archiveContentTypes
        panel.directoryURL = FileManager.default
            .urls(for: .downloadsDirectory, in: .userDomainMask)
            .first

        let response = await withCheckedContinuation { continuation in
            panel.begin { continuation.resume(returning: $0) }
        }

        guard response == .OK else { return [] }

        AppLog.importFlow.debug("Open panel returned \(panel.urls.count, privacy: .public) selection(s)")

        // The panel's sandbox extension lasts for the app's lifetime; the library
        // keeps it open for the session instead of stopping it here.
        return panel.urls.filter { url in
            FileManager.default.isReadableFile(atPath: url.path)
        }
    }

    /// RAR archives have no first-class system type, so the common extensions are
    /// used to build the panel's filter list.
    static var archiveContentTypes: [UTType] {
        let extensions = ["rar", "rev", "r00", "r01", "r02"]
        let types = extensions.compactMap { UTType(filenameExtension: $0) }
        return types.isEmpty ? [.data] : types
    }
}
