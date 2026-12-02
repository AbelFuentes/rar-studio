import Foundation

/// Result of inspecting one archive with `lsar`.
///
/// Immutable: totals and the folder tree are derived once, so the UI never
/// rebuilds them while scrolling or resizing.
struct ArchiveInspection: Identifiable, Equatable, Sendable {
    let id: UUID
    let archiveID: UUID
    let archiveName: String
    let archivePath: String
    let entries: [ArchiveEntry]
    let tree: [ArchiveTreeNode]
    let volumeNames: [String]
    let isEncrypted: Bool
    let isCorrupted: Bool
    let totalFiles: Int
    let totalDirectories: Int
    let totalUncompressedSize: Int64?
    let inspectedAt: Date
    let toolVersion: String?

    init(
        id: UUID = UUID(),
        archive: Archive,
        entries: [ArchiveEntry],
        tree: [ArchiveTreeNode]? = nil,
        volumeNames: [String] = [],
        isEncrypted: Bool = false,
        isCorrupted: Bool = false,
        inspectedAt: Date = Date(),
        toolVersion: String? = nil
    ) {
        self.id = id
        self.archiveID = archive.id
        self.archiveName = archive.displayName
        self.archivePath = archive.url.path
        self.entries = entries
        self.tree = tree ?? ArchiveTreeBuilder.build(from: entries)
        self.volumeNames = volumeNames
        self.isEncrypted = isEncrypted
        self.isCorrupted = isCorrupted
        self.inspectedAt = inspectedAt
        self.toolVersion = toolVersion

        self.totalFiles = entries.filter { $0.entryType == .file || $0.entryType == .symbolicLink }.count
        self.totalDirectories = entries.filter(\.isDirectory).count

        let sizes = entries.compactMap { $0.uncompressedSize }
        self.totalUncompressedSize = sizes.isEmpty ? nil : sizes.reduce(0, +)
    }

    var isEmpty: Bool { entries.isEmpty }

    var entryCountDescription: String {
        let fileWord = totalFiles == 1 ? "file" : "files"
        let folderWord = totalDirectories == 1 ? "folder" : "folders"
        return "\(totalFiles) \(fileWord) · \(totalDirectories) \(folderWord)"
    }
}
