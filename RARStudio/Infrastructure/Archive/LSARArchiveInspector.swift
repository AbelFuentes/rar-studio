import Foundation

/// `ArchiveInspecting` implementation backed by The Unarchiver's `lsar`.
///
/// Runs on the cooperative pool (never the main actor), passes arguments as an
/// array, and maps every failure mode to an `ArchiveInspectionError`.
struct LSARArchiveInspector: ArchiveInspecting {
    let locator: any LSARLocating
    let runner: any ProcessRunning
    let parser: LSAROutputParser

    init(
        locator: any LSARLocating = LSARExecutableLocator(),
        runner: any ProcessRunning = FoundationProcessRunner(),
        parser: LSAROutputParser = LSAROutputParser()
    ) {
        self.locator = locator
        self.runner = runner
        self.parser = parser
    }

    func inspect(_ archive: Archive, password: String?) async throws -> ArchiveInspection {
        guard let executable = locator.locate() else {
            throw ArchiveInspectionError.toolNotInstalled(
                searchedPaths: LSARExecutableLocator.candidatePaths(
                    environment: ProcessInfo.processInfo.environment
                )
            )
        }

        var arguments = ["-json"]
        var passwordProvided = false
        if let password, !password.isEmpty {
            // lsar 1.10 only supports a command-line password. This is the one
            // unavoidable exposure of the value; it is never logged or stored.
            arguments.append(contentsOf: ["-password", password])
            passwordProvided = true
        }
        arguments.append(archive.url.path)

        let output: ProcessOutput
        do {
            output = try await runner.run(executable: executable, arguments: arguments, standardInput: nil)
        } catch is CancellationError {
            throw ArchiveInspectionError.cancelled
        } catch let launchError as ProcessLaunchError {
            throw ArchiveInspectionError.processFailed(
                exitCode: -1,
                message: launchError.underlying.localizedDescription
            )
        } catch {
            throw ArchiveInspectionError.processFailed(exitCode: -1, message: error.localizedDescription)
        }

        try Task.checkCancellation()

        return try parser.parse(output: output, archive: archive, passwordProvided: passwordProvided)
    }
}
