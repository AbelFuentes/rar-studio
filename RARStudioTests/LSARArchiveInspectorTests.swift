import Foundation
import Testing
@testable import RARStudio

@Suite("LSARArchiveInspector")
struct LSARArchiveInspectorTests {
    private let archive = Archive(url: URL(fileURLWithPath: "/tmp/example.rar"))
    private let executable = URL(fileURLWithPath: "/opt/homebrew/bin/lsar")

    @Test("Reports a missing lsar installation")
    func reportsMissingTool() async {
        let inspector = LSARArchiveInspector(
            locator: StubLocator(url: nil),
            runner: RecordingRunner(output: LSARFixture.output("{}"))
        )

        do {
            _ = try await inspector.inspect(archive, password: nil)
            Issue.record("Expected toolNotInstalled")
        } catch let error as ArchiveInspectionError {
            guard case .toolNotInstalled = error else {
                Issue.record("Unexpected error: \(error)")
                return
            }
            #expect(error.isRetryable == false)
            #expect(error.recoverySuggestion?.contains("brew install unar") == true)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test("Runs lsar with JSON output and the archive path")
    func buildsArguments() async throws {
        let runner = RecordingRunner(output: LSARFixture.output(LSARFixture.nestedListing))
        let inspector = LSARArchiveInspector(locator: StubLocator(url: executable), runner: runner)

        let inspection = try await inspector.inspect(archive, password: nil)

        #expect(inspection.entries.count == 6)
        let arguments = await runner.recordedArguments()
        #expect(arguments == [["-json", "/tmp/example.rar"]])
    }

    @Test("Passes the password through lsar's only supported mechanism")
    func passesPassword() async throws {
        let runner = RecordingRunner(output: LSARFixture.output(LSARFixture.nestedListing))
        let inspector = LSARArchiveInspector(locator: StubLocator(url: executable), runner: runner)

        _ = try await inspector.inspect(archive, password: "secret")

        let arguments = await runner.recordedArguments()
        #expect(arguments == [["-json", "-password", "secret", "/tmp/example.rar"]])
    }

    @Test("Maps task cancellation to inspectionCancelled")
    func mapsCancellation() async {
        let inspector = LSARArchiveInspector(
            locator: StubLocator(url: executable),
            runner: CancellingRunner()
        )

        do {
            _ = try await inspector.inspect(archive, password: nil)
            Issue.record("Expected cancelled")
        } catch let error as ArchiveInspectionError {
            #expect(error == .cancelled)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test("Never includes the password in error diagnostics")
    func diagnosticsDoNotLeakPassword() async {
        let runner = RecordingRunner(
            output: LSARFixture.output(
                #"{"lsarFormatVersion":2,"lsarContents":[],"lsarError":2}"#,
                exitCode: 1
            )
        )
        let inspector = LSARArchiveInspector(locator: StubLocator(url: executable), runner: runner)

        do {
            _ = try await inspector.inspect(archive, password: "super-secret")
            Issue.record("Expected incorrectPassword")
        } catch let error as ArchiveInspectionError {
            #expect(error == .incorrectPassword)
            #expect(error.technicianMessage.contains("super-secret") == false)
            #expect(error.userMessage.contains("super-secret") == false)
            #expect((error.recoverySuggestion ?? "").contains("super-secret") == false)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }
}

@Suite("FoundationProcessRunner")
struct ProcessRunnerTests {
    @Test("Captures standard output and exit status")
    func capturesOutput() async throws {
        let output = try await FoundationProcessRunner().run(
            executable: URL(fileURLWithPath: "/bin/echo"),
            arguments: ["hello"],
            standardInput: nil
        )

        #expect(output.exitCode == 0)
        #expect(output.standardOutputText.trimmingCharacters(in: .whitespacesAndNewlines) == "hello")
    }

    @Test("Terminates the child process when the task is cancelled")
    func cancelsRunningProcess() async throws {
        let runner = FoundationProcessRunner()
        let task = Task {
            try await runner.run(
                executable: URL(fileURLWithPath: "/bin/sleep"),
                arguments: ["5"],
                standardInput: nil
            )
        }

        try await Task.sleep(for: .milliseconds(250))
        let start = ContinuousClock.now
        task.cancel()

        await #expect(throws: CancellationError.self) {
            try await task.value
        }
        #expect(ContinuousClock.now - start < .seconds(3))
    }
}
