import Foundation

/// Captured result of an external process invocation.
struct ProcessOutput: Sendable, Equatable {
    let exitCode: Int32
    let standardOutput: Data
    let standardError: Data

    var standardOutputText: String {
        String(decoding: standardOutput, as: UTF8.self)
    }

    var standardErrorText: String {
        String(decoding: standardError, as: UTF8.self)
    }
}

/// Executes an external tool with explicit arguments (never through a shell).
protocol ProcessRunning: Sendable {
    func run(executable: URL, arguments: [String], standardInput: Data?) async throws -> ProcessOutput
}

/// `Foundation.Process` based runner.
///
/// Both pipes are drained concurrently on background queues so a verbose tool
/// cannot fill a pipe buffer and deadlock. Cancelling the calling task sends
/// `SIGTERM`; the exit wait and pipe reads then finish normally.
struct FoundationProcessRunner: ProcessRunning {
    func run(executable: URL, arguments: [String], standardInput: Data? = nil) async throws -> ProcessOutput {
        try Task.checkCancellation()

        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.environment = ProcessInfo.processInfo.environment

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        if let standardInput {
            let inputPipe = Pipe()
            process.standardInput = inputPipe
            try? inputPipe.fileHandleForWriting.write(contentsOf: standardInput)
            try? inputPipe.fileHandleForWriting.close()
        } else {
            process.standardInput = FileHandle.nullDevice
        }

        // Foundation types are not Sendable; the boxes only carry them across
        // dispatch/continuation boundaries where access is strictly sequential.
        let processBox = UncheckedSendableBox(process)

        do {
            try process.run()
        } catch {
            throw ProcessLaunchError(underlying: error)
        }

        let outputHandle = UncheckedSendableBox(outputPipe.fileHandleForReading)
        let errorHandle = UncheckedSendableBox(errorPipe.fileHandleForReading)

        return try await withTaskCancellationHandler {
            async let outputData = Self.readToEnd(outputHandle.value)
            async let errorData = Self.readToEnd(errorHandle.value)
            let exitCode = await Self.waitForExit(processBox.value)
            let (standardOutputData, standardErrorData) = await (outputData, errorData)

            try Task.checkCancellation()

            return ProcessOutput(
                exitCode: exitCode,
                standardOutput: standardOutputData,
                standardError: standardErrorData
            )
        } onCancel: {
            if processBox.value.isRunning {
                processBox.value.terminate()
            }
        }
    }

    private static func readToEnd(_ handle: FileHandle) async -> Data {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let data = (try? handle.readToEnd()) ?? Data()
                try? handle.close()
                continuation.resume(returning: data)
            }
        }
    }

    private static func waitForExit(_ process: Process) async -> Int32 {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                process.waitUntilExit()
                continuation.resume(returning: process.terminationStatus)
            }
        }
    }
}

/// The process could not be started (missing execution permission, bad path…).
struct ProcessLaunchError: Error, Sendable {
    let underlying: any Error
}

/// Carries a non-Sendable reference across a concurrency boundary.
private final class UncheckedSendableBox<Value>: @unchecked Sendable {
    let value: Value
    init(_ value: Value) { self.value = value }
}
