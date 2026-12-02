import Foundation
@testable import RARStudio

/// Test double for `ArchiveInspecting`.
///
/// Records calls and passwords, can fail a configurable number of times, and
/// returns a small deterministic listing. No real archive or Homebrew needed.
actor StubInspector: ArchiveInspecting {
    static let defaultEntries: [ArchiveEntry] = [
        ArchiveEntry(id: "0|Documents", path: "Documents", entryType: .directory),
        ArchiveEntry(
            id: "1|Documents/readme.txt",
            path: "Documents/readme.txt",
            entryType: .file,
            uncompressedSize: 20,
            compressedSize: 20
        )
    ]

    private let entries: [ArchiveEntry]
    private var pendingErrors: [ArchiveInspectionError]
    private let delay: Duration?
    private(set) var callCount = 0
    private(set) var passwords: [String?] = []

    init(
        entries: [ArchiveEntry] = StubInspector.defaultEntries,
        errors: [ArchiveInspectionError] = [],
        delay: Duration? = nil
    ) {
        self.entries = entries
        self.pendingErrors = errors
        self.delay = delay
    }

    func inspect(_ archive: Archive, password: String?) async throws -> ArchiveInspection {
        callCount += 1
        passwords.append(password)

        if let delay {
            try await Task.sleep(for: delay)
        }

        if !pendingErrors.isEmpty {
            throw pendingErrors.removeFirst()
        }

        return ArchiveInspection(archive: archive, entries: entries, volumeNames: [archive.url.displayFileName])
    }
}

/// Locator stub: either finds a tool or simulates a missing installation.
struct StubLocator: LSARLocating {
    var url: URL?

    func locate() -> URL? { url }
}

/// Runner stub that records invocations and returns canned output.
actor RecordingRunner: ProcessRunning {
    struct Invocation: Sendable, Equatable {
        let executable: URL
        let arguments: [String]
    }

    private let output: ProcessOutput
    private(set) var invocations: [Invocation] = []

    init(output: ProcessOutput) {
        self.output = output
    }

    func run(executable: URL, arguments: [String], standardInput: Data?) async throws -> ProcessOutput {
        invocations.append(Invocation(executable: executable, arguments: arguments))
        return output
    }

    func recordedArguments() -> [[String]] {
        invocations.map(\.arguments)
    }
}

/// Runner stub that immediately reports cancellation.
struct CancellingRunner: ProcessRunning {
    func run(executable: URL, arguments: [String], standardInput: Data?) async throws -> ProcessOutput {
        throw CancellationError()
    }
}

/// Builds `lsar` output fixtures.
enum LSARFixture {
    static func output(_ json: String, exitCode: Int32 = 0, stderr: String = "") -> ProcessOutput {
        ProcessOutput(
            exitCode: exitCode,
            standardOutput: Data(json.utf8),
            standardError: Data(stderr.utf8)
        )
    }

    static let nestedListing = """
    {
      "lsarFormatVersion": 2,
      "lsarContents": [
        {
          "XADIndex": 0,
          "XADFileName": "readme.txt",
          "XADFileSize": 1240,
          "XADCompressedSize": 620,
          "XADLastModificationDate": "2011-06-26 21:53:46 +0000"
        },
        {
          "XADIndex": 1,
          "XADFileName": "Documents",
          "XADIsDirectory": true,
          "XADFileSize": 0
        },
        {
          "XADIndex": 2,
          "XADFileName": "Documents/Images/photo1.jpg",
          "XADFileSize": 2400,
          "XADCompressedSize": 2100,
          "XADIsEncrypted": true
        },
        {
          "XADIndex": 3,
          "XADFileName": "Documents/Images/photo2.jpg",
          "XADFileSize": 3600,
          "XADCompressedSize": 3000
        },
        {
          "XADIndex": 4,
          "XADFileName": "Documents/Reports/report.pdf",
          "XADFileSize": 88000,
          "XADCompressedSize": 41000
        },
        {
          "XADIndex": 5,
          "XADFileName": "link",
          "XADIsLink": true,
          "XADFileSize": 8
        }
      ],
      "lsarFormatName": "RAR",
      "lsarProperties": {
        "XADArchiveName": "example.rar",
        "XADVolumes": ["example.rar"]
      }
    }
    """
}
