import Foundation

/// A single entry inside an archive.
///
/// `parentPath` is derived from the archive path, so the model is self-describing
/// and the tree can be rebuilt without an archive database.
struct ArchiveEntry: Identifiable, Equatable, Hashable, Sendable {
    enum EntryType: String, Hashable, Sendable {
        case directory
        case file
        case symbolicLink
        case unknown

        var displayName: String {
            switch self {
            case .directory: "Folder"
            case .file: "File"
            case .symbolicLink: "Symbolic link"
            case .unknown: "Unknown"
            }
        }
    }

    /// Stable identifier across inspections: archived index plus path.
    let id: String
    /// Full path inside the archive, using `/` separators and no trailing slash.
    let path: String
    let name: String
    let parentPath: String?
    let entryType: EntryType
    let uncompressedSize: Int64?
    let compressedSize: Int64?
    let modificationDate: Date?
    let isEncrypted: Bool

    init(
        id: String,
        path: String,
        entryType: EntryType,
        uncompressedSize: Int64? = nil,
        compressedSize: Int64? = nil,
        modificationDate: Date? = nil,
        isEncrypted: Bool = false
    ) {
        let normalizedPath = Self.normalize(path)
        self.id = id
        self.path = normalizedPath
        self.name = Self.name(from: normalizedPath)
        self.parentPath = Self.parentPath(of: normalizedPath)
        self.entryType = entryType
        self.uncompressedSize = uncompressedSize
        self.compressedSize = compressedSize
        self.modificationDate = modificationDate
        self.isEncrypted = isEncrypted
    }

    var isDirectory: Bool { entryType == .directory }

    /// Removes leading slashes, `./` prefixes and trailing slashes.
    static func normalize(_ path: String) -> String {
        var value = path.replacingOccurrences(of: "\\", with: "/")
        while value.hasPrefix("./") {
            value.removeFirst(2)
        }
        while value.hasPrefix("/") {
            value.removeFirst()
        }
        while value.hasSuffix("/") {
            value.removeLast()
        }
        return value
    }

    static func name(from path: String) -> String {
        guard let separator = path.lastIndex(of: "/") else { return path }
        let name = path[path.index(after: separator)...]
        return name.isEmpty ? path : String(name)
    }

    static func parentPath(of path: String) -> String? {
        guard let separator = path.lastIndex(of: "/") else { return nil }
        let parent = path[..<separator]
        return parent.isEmpty ? nil : String(parent)
    }
}
