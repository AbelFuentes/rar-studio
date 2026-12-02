import SwiftUI

/// SF Symbol mapping for archive entries.
enum ArchiveEntryIcon {
    static func systemImage(for entry: ArchiveEntry) -> String {
        switch entry.entryType {
        case .directory:
            return "folder.fill"
        case .symbolicLink:
            return "link"
        case .unknown:
            return "questionmark.square.dashed"
        case .file:
            return fileSymbol(for: (entry.name as NSString).pathExtension.lowercased())
        }
    }

    private static func fileSymbol(for fileExtension: String) -> String {
        switch fileExtension {
        case "rar", "zip", "7z", "tar", "gz", "bz2", "xz", "dmg", "iso":
            return "doc.zipper"
        case "jpg", "jpeg", "png", "gif", "heic", "tiff", "webp", "bmp":
            return "photo"
        case "pdf":
            return "doc.richtext"
        case "txt", "md", "rtf", "log":
            return "doc.text"
        case "csv", "xls", "xlsx", "numbers":
            return "tablecells"
        case "mp4", "mov", "mkv", "avi", "webm":
            return "film"
        case "mp3", "wav", "flac", "m4a", "aac":
            return "music.note"
        case "swift", "js", "ts", "py", "json", "html", "css":
            return "chevron.left.forwardslash.chevron.right"
        default:
            return "doc"
        }
    }

    static func tint(for entry: ArchiveEntry) -> Color {
        switch entry.entryType {
        case .directory: RARColor.accent
        case .symbolicLink: RARColor.secondary
        case .unknown: RARColor.textTertiary
        case .file: RARColor.textSecondary
        }
    }
}
