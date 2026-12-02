import Foundation

/// Abstraction over `lsar` discovery so tests never depend on Homebrew.
protocol LSARLocating: Sendable {
    func locate() -> URL?
}

/// Finds the `lsar` executable without assuming one install location.
struct LSARExecutableLocator: LSARLocating {
    /// Common Homebrew (Apple Silicon and Intel), MacPorts and system locations.
    static let defaultCandidatePaths: [String] = [
        "/opt/homebrew/bin/lsar",
        "/usr/local/bin/lsar",
        "/opt/local/bin/lsar",
        "/usr/bin/lsar",
        "/bin/lsar"
    ]

    var environment: [String: String] = ProcessInfo.processInfo.environment

    /// Candidate paths in priority order: the standard locations first, then
    /// every directory on `PATH` (covers custom prefixes).
    static func candidatePaths(environment: [String: String]) -> [String] {
        var paths = defaultCandidatePaths
        if let pathVariable = environment["PATH"] {
            for directory in pathVariable.split(separator: ":") where !directory.isEmpty {
                let candidate = String(directory) + "/lsar"
                if !paths.contains(candidate) {
                    paths.append(candidate)
                }
            }
        }
        return paths
    }

    func locate() -> URL? {
        let candidates = Self.candidatePaths(environment: environment)
        for path in candidates where FileManager.default.isExecutableFile(atPath: path) {
            return URL(fileURLWithPath: path)
        }
        return nil
    }

    var searchedPathsDescription: String {
        Self.candidatePaths(environment: environment).joined(separator: ", ")
    }
}
