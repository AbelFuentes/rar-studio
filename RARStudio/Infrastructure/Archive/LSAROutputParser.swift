import Foundation

/// Converts `lsar -json` output into `ArchiveInspection` values.
///
/// Error semantics were verified against lsar 1.10.7:
/// - header-encrypted archive without a password: exit 2, stderr says a password
///   is required, stdout is truncated and therefore not valid JSON;
/// - wrong password: exit 1, valid JSON with `"lsarError": 2` and no contents;
/// - unreadable/unknown format: exit 1 with `"lsarError": 0`;
/// - missing file: exit 1 with `"lsarError": 11`.
struct LSAROutputParser: Sendable {
    private static let dateFormat = "yyyy-MM-dd HH:mm:ss Z"

    func parse(output: ProcessOutput, archive: Archive, passwordProvided: Bool) throws -> ArchiveInspection {
        let listing = try? JSONDecoder().decode(LSARListing.self, from: output.standardOutput)

        if let failure = failure(output: output, listing: listing, passwordProvided: passwordProvided) {
            throw failure
        }

        guard let listing else {
            throw ArchiveInspectionError.invalidOutput(reason: "response was not valid JSON")
        }

        if let formatName = listing.formatName, formatName.uppercased() != "RAR" {
            throw ArchiveInspectionError.unsupportedFormat(detected: formatName.uppercased())
        }

        let entries = Self.makeEntries(from: listing.contents ?? [])
        let properties = listing.properties
        let isEncrypted = properties?.isEncrypted == true
            || entries.contains(where: \.isEncrypted)

        return ArchiveInspection(
            archive: archive,
            entries: entries,
            volumeNames: properties?.volumes ?? [],
            isEncrypted: isEncrypted,
            isCorrupted: properties?.isCorrupted == true || listing.contents?.contains(where: { $0.isCorrupted == true }) == true
        )
    }

    /// Returns a typed failure when the invocation did not produce a usable listing.
    private func failure(output: ProcessOutput, listing: LSARListing?, passwordProvided: Bool) -> ArchiveInspectionError? {
        let errorText = output.standardErrorText.lowercased()

        if errorText.contains("requires a password") || errorText.contains("missing or wrong password") {
            return passwordProvided ? .incorrectPassword : .passwordRequired
        }

        if output.exitCode == 2 {
            // lsar exits 2 when it stops because a password is needed.
            return passwordProvided ? .incorrectPassword : .passwordRequired
        }

        if let code = listing?.errorCode, output.exitCode != 0 {
            switch code {
            case 2:
                return passwordProvided ? .incorrectPassword : .passwordRequired
            case 11:
                return .invalidArchive
            case 0:
                return .unsupportedFormat(detected: nil)
            default:
                return .processFailed(exitCode: output.exitCode, message: Self.diagnosticSnippet(output))
            }
        }

        if output.exitCode != 0 {
            return .processFailed(exitCode: output.exitCode, message: Self.diagnosticSnippet(output))
        }

        return nil
    }

    /// Short single-line diagnostic; never includes user input beyond lsar's own text.
    private static func diagnosticSnippet(_ output: ProcessOutput) -> String {
        let text = output.standardErrorText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\n", with: " ")
        return text.isEmpty ? "no diagnostic output" : String(text.prefix(400))
    }

    static func makeEntries(from rawEntries: [LSAREntry]) -> [ArchiveEntry] {
        var seenIDs = Set<String>()
        var entries: [ArchiveEntry] = []

        for (position, raw) in rawEntries.enumerated() {
            let trimmedPath = raw.fileName.trimmingCharacters(in: .whitespacesAndNewlines)
            let path = ArchiveEntry.normalize(trimmedPath)
            guard !path.isEmpty else { continue }

            let type: ArchiveEntry.EntryType
            if raw.isDirectory == true || trimmedPath.hasSuffix("/") {
                type = .directory
            } else if raw.isLink == true {
                type = .symbolicLink
            } else {
                type = .file
            }

            let index = raw.index ?? position
            var identifier = "\(index)|\(path)"
            var suffix = 1
            // Archives may contain duplicate paths; keep identifiers unique.
            while !seenIDs.insert(identifier).inserted {
                suffix += 1
                identifier = "\(index)#\(suffix)|\(path)"
            }

            let isDirectory = type == .directory
            entries.append(
                ArchiveEntry(
                    id: identifier,
                    path: path,
                    entryType: type,
                    uncompressedSize: isDirectory ? nil : raw.fileSize?.value,
                    compressedSize: isDirectory ? nil : raw.compressedSize?.value,
                    modificationDate: parseDate(raw.modificationDate),
                    isEncrypted: raw.isEncrypted == true
                )
            )
        }

        return entries
    }

    static func parseDate(_ value: String?) -> Date? {
        guard let value else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = dateFormat
        return formatter.date(from: value)
    }
}
