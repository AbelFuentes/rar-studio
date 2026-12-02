import Foundation

/// Typed failures produced by the inspection pipeline.
///
/// `userMessage` and `recoverySuggestion` are safe to show in the UI.
/// `technicianMessage` is for logs and diagnostics; it never contains passwords.
enum ArchiveInspectionError: Error, Equatable, Sendable {
    case toolNotInstalled(searchedPaths: [String])
    case invalidArchive
    case unsupportedFormat(detected: String?)
    case passwordRequired
    case incorrectPassword
    case missingVolumes([String])
    case permissionDenied
    case cancelled
    case processFailed(exitCode: Int32, message: String)
    case invalidOutput(reason: String)

    var userMessage: String {
        switch self {
        case .toolNotInstalled:
            "The lsar tool is not installed."
        case .invalidArchive:
            "This file is not a readable archive."
        case let .unsupportedFormat(detected):
            if let detected {
                "\(detected) archives are not supported."
            } else {
                "This archive format is not supported."
            }
        case .passwordRequired:
            "This archive requires a password."
        case .incorrectPassword:
            "That password did not work."
        case .missingVolumes:
            "Some archive volumes are missing."
        case .permissionDenied:
            "RAR Studio cannot read this file."
        case .cancelled:
            "Inspection was cancelled."
        case .processFailed:
            "lsar stopped unexpectedly."
        case .invalidOutput:
            "lsar returned output that could not be read."
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .toolNotInstalled:
            "Install The Unarchiver’s command-line tools with “brew install unar”, then retry. RAR Studio never installs software for you."
        case .invalidArchive:
            "Check that the file is a valid RAR archive and that it is not truncated."
        case .unsupportedFormat:
            "RAR Studio inspects RAR archives. Other archive formats are not supported yet."
        case .passwordRequired:
            "Enter the archive password to inspect its contents."
        case .incorrectPassword:
            "Check the password and try again. Passwords are never stored."
        case let .missingVolumes(names):
            "Add the missing volume\(names.count == 1 ? "" : "s") to the same folder: \(names.prefix(3).joined(separator: ", "))\(names.count > 3 ? "…" : "")."
        case .permissionDenied:
            "Re-import the archive so RAR Studio receives permission to read it."
        case .cancelled:
            nil
        case .processFailed:
            "Retry the inspection. If it keeps failing, check that lsar runs correctly in Terminal."
        case .invalidOutput:
            "Retry the inspection. If the problem persists, the archive may use a format this lsar version cannot report."
        }
    }

    /// Whether re-running the inspection can reasonably fix the failure.
    var isRetryable: Bool {
        switch self {
        case .cancelled, .toolNotInstalled, .missingVolumes, .unsupportedFormat:
            false
        case .invalidArchive, .permissionDenied, .passwordRequired, .incorrectPassword,
             .processFailed, .invalidOutput:
            true
        }
    }

    var isPasswordRelated: Bool {
        self == .passwordRequired || self == .incorrectPassword
    }

    var technicianMessage: String {
        switch self {
        case let .toolNotInstalled(paths):
            "lsar not found. Searched: \(paths.joined(separator: ", "))"
        case .invalidArchive:
            "lsar reported an unreadable or missing archive file."
        case let .unsupportedFormat(detected):
            "Unsupported archive format: \(detected ?? "unknown")."
        case .passwordRequired:
            "Archive requires a password."
        case .incorrectPassword:
            "lsar rejected the supplied password."
        case let .missingVolumes(names):
            "Missing archive volumes: \(names.joined(separator: ", "))"
        case .permissionDenied:
            "The selected file could not be read (sandbox or filesystem permissions)."
        case .cancelled:
            "Inspection task cancelled."
        case let .processFailed(exitCode, message):
            "lsar exited with code \(exitCode): \(message)"
        case let .invalidOutput(reason):
            "Unable to parse lsar output: \(reason)"
        }
    }
}
