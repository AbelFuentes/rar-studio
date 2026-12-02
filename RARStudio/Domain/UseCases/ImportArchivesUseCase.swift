import Foundation

/// Validates user-selected files and turns the supported ones into `Archive` values.
///
/// This is the only place that decides which file extensions count as RAR
/// archives: `.rar`, `.rev` and split volumes named `r00`, `r01`, ….
struct ImportArchivesUseCase: Sendable {
    static let supportedExtensions: Set<String> = ["rar", "rev"]

    /// Returns accepted archives in input order, without duplicates.
    func callAsFunction(_ urls: [URL]) -> [Archive] {
        var seenURLs = Set<URL>()
        var archives: [Archive] = []

        for url in urls {
            let standardized = url.standardizedFileURL
            guard Self.isSupported(standardized) else { continue }
            guard seenURLs.insert(standardized).inserted else { continue }
            archives.append(Archive(url: standardized))
        }

        return archives
    }

    static func isSupported(_ url: URL) -> Bool {
        let fileExtension = url.normalizedFileExtension
        if supportedExtensions.contains(fileExtension) { return true }
        // Old-style split volumes: r00 … r99
        return fileExtension.count == 3
            && fileExtension.hasPrefix("r")
            && fileExtension.dropFirst().allSatisfy(\.isNumber)
    }
}
