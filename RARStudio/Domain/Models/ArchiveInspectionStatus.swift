import Foundation

/// Inspection state of one archive in the session.
enum ArchiveInspectionStatus: Equatable, Sendable {
    case notInspected
    case inspecting
    case inspected
    case passwordRequired
    case unsupported(String)
    case failed(ArchiveInspectionError)

    var title: String {
        switch self {
        case .notInspected: "Not inspected"
        case .inspecting: "Inspecting…"
        case .inspected: "Inspected"
        case .passwordRequired: "Password required"
        case let .unsupported(reason): reason
        case let .failed(error): error.userMessage
        }
    }

    var isBusy: Bool { self == .inspecting }

    var isFailure: Bool {
        if case .failed = self { return true }
        if case .unsupported = self { return true }
        return false
    }

    var error: ArchiveInspectionError? {
        switch self {
        case let .failed(error): error
        case .passwordRequired: .passwordRequired
        default: nil
        }
    }
}
