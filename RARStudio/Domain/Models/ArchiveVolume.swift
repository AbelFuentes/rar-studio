import Foundation

/// Role of a file inside a (possibly multipart) archive set.
enum ArchiveVolumeRole: Equatable, Sendable {
    case singleArchive
    case firstVolume
    case continuationVolume
    case recoveryVolume
    /// A split-looking name that could not be confirmed as part of a RAR set.
    case ambiguous

    var isInspectable: Bool {
        self == .singleArchive || self == .firstVolume
    }
}

/// Filename-level knowledge about RAR volume naming conventions.
///
/// Pure naming logic: no filesystem access, so it is fully unit-testable.
enum ArchiveVolumeNaming {
    struct Parsed: Equatable, Sendable {
        let role: ArchiveVolumeRole
        /// Name of the logical archive, e.g. `photos.rar`.
        let setName: String
        let volumeNumber: Int?
        let isPartStyle: Bool
    }

    static func parse(fileName: String) -> Parsed? {
        guard let dotIndex = fileName.lastIndex(of: ".") else { return nil }
        let stem = String(fileName[..<dotIndex])
        let fileExtension = String(fileName[fileName.index(after: dotIndex)...]).lowercased()
        guard !stem.isEmpty else { return nil }

        switch fileExtension {
        case "rar":
            if let part = parsePartSuffix(stem) {
                return Parsed(
                    role: part.number == 1 ? .firstVolume : .continuationVolume,
                    setName: part.base + ".rar",
                    volumeNumber: part.number,
                    isPartStyle: true
                )
            }
            return Parsed(
                role: .singleArchive,
                setName: fileName,
                volumeNumber: nil,
                isPartStyle: false
            )

        case "rev":
            return Parsed(
                role: .recoveryVolume,
                setName: stem + ".rar",
                volumeNumber: nil,
                isPartStyle: false
            )

        default:
            // Legacy volumes: .r00, .r01, …
            if fileExtension.count == 3,
               fileExtension.hasPrefix("r"),
               let number = Int(fileExtension.dropFirst()) {
                return Parsed(
                    role: .continuationVolume,
                    setName: stem + ".rar",
                    volumeNumber: number,
                    isPartStyle: false
                )
            }

            // Numbered split files: .001, .002, … Only RAR content is treated as RAR.
            if fileExtension.count == 3,
               fileExtension.allSatisfy(\.isNumber),
               let number = Int(fileExtension) {
                return Parsed(
                    role: .ambiguous,
                    setName: stem,
                    volumeNumber: number,
                    isPartStyle: false
                )
            }

            return nil
        }
    }

    /// Splits `archive.part01` into (`archive`, 1).
    static func parsePartSuffix(_ stem: String) -> (base: String, number: Int)? {
        guard let range = stem.range(of: ".part", options: .backwards) else { return nil }
        let digits = stem[range.upperBound...]
        guard !digits.isEmpty, digits.count <= 5, digits.allSatisfy(\.isNumber), let number = Int(digits) else {
            return nil
        }
        let base = String(stem[..<range.lowerBound])
        guard !base.isEmpty else { return nil }
        return (base, number)
    }
}

/// Result of resolving an archive file against its sibling volumes.
struct ArchiveVolumeResolution: Equatable, Sendable {
    let role: ArchiveVolumeRole
    let logicalName: String
    /// The volume that should be handed to `lsar` (normally the first volume).
    let canonicalURL: URL
    /// Volumes that exist next to the file, including the canonical one.
    let volumes: [URL]
    /// Volume file names that the set expects but that are not present.
    let missingVolumes: [String]
}

/// Combines naming rules with the directory listing to group multipart sets.
enum ArchiveVolumeResolver {
    /// - Parameters:
    ///   - url: the imported file.
    ///   - siblingFileNames: names of files in the same directory.
    ///   - isRARArchive: result of a signature probe; only consulted for ambiguous names.
    static func resolve(url: URL, siblingFileNames: [String], isRARArchive: Bool) -> ArchiveVolumeResolution {
        let fileName = url.displayFileName
        guard let parsed = ArchiveVolumeNaming.parse(fileName: fileName) else {
            return ArchiveVolumeResolution(
                role: .ambiguous,
                logicalName: fileName,
                canonicalURL: url,
                volumes: [url],
                missingVolumes: []
            )
        }

        let directory = url.deletingLastPathComponent()
        let lowercasedSiblings = siblingFileNames.map { ($0, $0.lowercased()) }

        func siblingURL(_ name: String) -> URL {
            directory.appendingPathComponent(name)
        }

        /// Names of siblings that match a lowercased prefix and a numeric suffix.
        func numberedSiblings(prefix: String, suffix: String) -> [(number: Int, name: String)] {
            lowercasedSiblings.compactMap { original, lower in
                guard !lower.isEmpty,
                      lower.hasPrefix(prefix),
                      lower.hasSuffix(suffix),
                      lower.count >= prefix.count + suffix.count else { return nil }
                let start = lower.index(lower.startIndex, offsetBy: prefix.count)
                let end = lower.index(lower.endIndex, offsetBy: -suffix.count)
                guard start <= end else { return nil }
                let digits = lower[start..<end]
                guard !digits.isEmpty, digits.allSatisfy(\.isNumber), let number = Int(digits) else { return nil }
                return (number, original)
            }
        }

        func missingNames(prefix: String, suffix: String, numbers: [Int], minimum: Int, width: Int) -> [String] {
            guard let highest = numbers.max(), highest >= minimum else { return [] }
            let present = Set(numbers)
            return (minimum...highest)
                .filter { !present.contains($0) }
                .map { number in
                    let digits = String(number)
                    let padded = digits.count >= width
                        ? digits
                        : String(repeating: "0", count: width - digits.count) + digits
                    return "\(prefix)\(padded)\(suffix)"
                }
        }

        func digitWidth(of names: [String], prefixLowercased: String) -> Int {
            guard let name = names.first(where: { $0.lowercased().hasPrefix(prefixLowercased) }) else { return 1 }
            let rest = name.lowercased().dropFirst(prefixLowercased.count)
            let digits = rest.prefix { $0.isNumber }
            return max(1, digits.count)
        }

        switch parsed.role {
        case .singleArchive, .firstVolume:
            if parsed.isPartStyle {
                let base = partBaseName(parsed.setName, fallback: fileName)
                let parts = numberedSiblings(prefix: base.lowercased() + ".part", suffix: ".rar")
                let sorted = parts.sorted { $0.number < $1.number }.map { siblingURL($0.name) }
                let canonical = sorted.first ?? url
                return ArchiveVolumeResolution(
                    role: .firstVolume,
                    logicalName: base + ".rar",
                    canonicalURL: canonical,
                    volumes: sorted,
                    missingVolumes: missingNames(
                        prefix: base + ".part",
                        suffix: ".rar",
                        numbers: parts.map(\.number),
                        minimum: 1,
                        width: digitWidth(of: parts.map(\.name), prefixLowercased: base.lowercased() + ".part")
                    )
                )
            }

            // A `.rar` file may be the first volume of an old-style set (.r00, .r01, …).
            let legacy = numberedSiblings(prefix: baseStem(fileName) + ".r", suffix: "")
            guard !legacy.isEmpty else {
                return ArchiveVolumeResolution(
                    role: .singleArchive,
                    logicalName: fileName,
                    canonicalURL: url,
                    volumes: [url],
                    missingVolumes: []
                )
            }

            let volumeURLs = [url] + legacy.sorted { $0.number < $1.number }.map { siblingURL($0.name) }
            return ArchiveVolumeResolution(
                role: .firstVolume,
                logicalName: fileName,
                canonicalURL: url,
                volumes: volumeURLs,
                missingVolumes: missingNames(
                    prefix: baseStem(fileName) + ".r",
                    suffix: "",
                    numbers: legacy.map(\.number),
                    minimum: 0,
                    width: 2
                )
            )

        case .continuationVolume:
            if parsed.isPartStyle {
                let base = partBaseName(parsed.setName, fallback: fileName)
                let parts = numberedSiblings(prefix: base.lowercased() + ".part", suffix: ".rar")
                let sorted = parts.sorted { $0.number < $1.number }.map { siblingURL($0.name) }
                let canonical = sorted.first ?? url
                return ArchiveVolumeResolution(
                    role: .firstVolume,
                    logicalName: base + ".rar",
                    canonicalURL: canonical,
                    volumes: sorted,
                    missingVolumes: missingNames(
                        prefix: base + ".part",
                        suffix: ".rar",
                        numbers: parts.map(\.number),
                        minimum: 1,
                        width: digitWidth(of: parts.map(\.name), prefixLowercased: base.lowercased() + ".part")
                    )
                )
            }

            // Legacy .r00/.r01 volumes.
            let base = parsed.setName // "<stem>.rar"
            let baseURL = siblingURL(base)
            let baseExists = lowercasedSiblings.contains { $0.1 == base.lowercased() }
            let legacy = numberedSiblings(prefix: baseStem(base) + ".r", suffix: "")
            let sortedLegacy = legacy.sorted { $0.number < $1.number }.map { siblingURL($0.name) }
            var volumes = sortedLegacy
            if baseExists { volumes.insert(baseURL, at: 0) }
            var missing = missingNames(
                prefix: baseStem(base) + ".r",
                suffix: "",
                numbers: legacy.map(\.number),
                minimum: 0,
                width: 2
            )
            if !baseExists { missing.insert(base, at: 0) }
            return ArchiveVolumeResolution(
                role: .firstVolume,
                logicalName: base,
                canonicalURL: baseExists ? baseURL : url,
                volumes: volumes.isEmpty ? [url] : volumes,
                missingVolumes: missing
            )

        case .recoveryVolume:
            let base = parsed.setName
            let baseURL = siblingURL(base)
            let baseExists = lowercasedSiblings.contains { $0.1 == base.lowercased() }
            let legacy = numberedSiblings(prefix: baseStem(base) + ".r", suffix: "")
            let sortedLegacy = legacy.sorted { $0.number < $1.number }.map { siblingURL($0.name) }
            var volumes = sortedLegacy
            if baseExists { volumes.insert(baseURL, at: 0) }
            volumes.append(url)
            return ArchiveVolumeResolution(
                role: .recoveryVolume,
                logicalName: base,
                canonicalURL: baseExists ? baseURL : url,
                volumes: volumes,
                missingVolumes: []
            )

        case .ambiguous:
            guard isRARArchive, let number = parsed.volumeNumber else {
                return ArchiveVolumeResolution(
                    role: .ambiguous,
                    logicalName: fileName,
                    canonicalURL: url,
                    volumes: [url],
                    missingVolumes: []
                )
            }
            let base = parsed.setName
            let parts = numberedSiblings(prefix: base.lowercased() + ".", suffix: "")
                .filter { $0.name.count == base.count + 4 }
            let sorted = parts.sorted { $0.number < $1.number }.map { siblingURL($0.name) }
            let first = sorted.first { $0.displayFileName.lowercased() == base.lowercased() + ".001" }
            return ArchiveVolumeResolution(
                role: number == 1 ? .firstVolume : .continuationVolume,
                logicalName: base,
                canonicalURL: first ?? url,
                volumes: sorted.isEmpty ? [url] : sorted,
                missingVolumes: missingNames(
                    prefix: base + ".",
                    suffix: "",
                    numbers: parts.map(\.number),
                    minimum: 1,
                    width: 3
                )
            )
        }
    }

    /// File name without its last extension, used to build sibling names.
    private static func baseStem(_ fileName: String) -> String {
        guard let dotIndex = fileName.lastIndex(of: ".") else { return fileName }
        return String(fileName[..<dotIndex])
    }

    /// `archive.rar` → `archive`, for building `<base>.partNN.rar` sibling names.
    private static func partBaseName(_ setName: String, fallback: String) -> String {
        guard setName.lowercased().hasSuffix(".rar") else { return baseStem(fallback) }
        return String(setName.dropLast(4))
    }
}
