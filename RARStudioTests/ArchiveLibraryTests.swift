import Foundation
import Testing
@testable import RARStudio

@Suite("ArchiveLibrary")
@MainActor
struct ArchiveLibraryTests {
    private func makeTemporaryDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("rarstudio-library-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private func write(_ name: String, in directory: URL) throws -> URL {
        let url = directory.appendingPathComponent(name)
        try Data("x".utf8).write(to: url)
        return url
    }

    @Test("Automatically inspects imported archives")
    func autoInspectsImportedArchive() async {
        let inspector = StubInspector()
        let library = ArchiveLibrary(inspector: inspector)
        let archive = Archive(url: URL(fileURLWithPath: "/tmp/example.rar"))

        library.add([archive])
        await library.waitForInspections()

        let callCount = await inspector.callCount
        #expect(library.items.count == 1)
        #expect(library.items.first?.status == .inspected)
        #expect(library.items.first?.inspection?.entries.count == 2)
        #expect(callCount == 1)
    }

    @Test("Does not inspect the same archive twice")
    func doesNotDuplicateArchives() async {
        let inspector = StubInspector()
        let library = ArchiveLibrary(inspector: inspector)
        let url = URL(fileURLWithPath: "/tmp/example.rar")

        library.add([Archive(url: url)])
        await library.waitForInspections()
        library.add([Archive(url: url)])
        await library.waitForInspections()

        let callCount = await inspector.callCount
        #expect(library.items.count == 1)
        #expect(callCount == 1)
    }

    @Test("Surfaces a missing lsar tool")
    func reportsMissingTool() async {
        let inspector = StubInspector(errors: [.toolNotInstalled(searchedPaths: ["/opt/homebrew/bin/lsar"])])
        let library = ArchiveLibrary(inspector: inspector)

        library.add([Archive(url: URL(fileURLWithPath: "/tmp/example.rar"))])
        await library.waitForInspections()

        let status = library.items.first?.status
        #expect(status == .failed(.toolNotInstalled(searchedPaths: ["/opt/homebrew/bin/lsar"])))
        #expect(status?.isFailure == true)
    }

    @Test("Prompts for a password and succeeds after a retry")
    func passwordRetrySucceeds() async {
        let inspector = StubInspector(errors: [.passwordRequired])
        let library = ArchiveLibrary(inspector: inspector)
        let archive = Archive(url: URL(fileURLWithPath: "/tmp/locked.rar"))

        let ids = library.add([archive])
        await library.waitForInspections()

        #expect(library.items.first?.status == .failed(.passwordRequired))
        #expect(library.items.first?.status.error?.isPasswordRelated == true)

        guard let itemID = ids.first else {
            Issue.record("Expected the archive to be added")
            return
        }

        await library.inspect(itemID: itemID, password: "secret")

        let passwords = await inspector.passwords
        #expect(library.items.first?.status == .inspected)
        #expect(library.items.first?.inspection != nil)
        #expect(passwords.contains("secret"))
    }

    @Test("Groups multipart volumes into a single logical archive")
    func groupsMultipartVolumes() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let part1 = try write("photos.part01.rar", in: directory)
        _ = try write("photos.part02.rar", in: directory)
        _ = try write("photos.part03.rar", in: directory)

        let inspector = StubInspector()
        let library = ArchiveLibrary(inspector: inspector)

        library.add([Archive(url: part1)])
        _ = try write("unrelated.txt", in: directory)
        library.add([Archive(url: directory.appendingPathComponent("photos.part02.rar"))])
        await library.waitForInspections()

        let callCount = await inspector.callCount
        #expect(library.items.count == 1)
        #expect(library.items.first?.volumes.count == 3)
        #expect(library.items.first?.isMultipart == true)
        #expect(library.items.first?.name == "photos.rar")
        #expect(callCount == 1)
    }

    @Test("Reports missing volumes instead of inspecting")
    func reportsMissingVolumes() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let part1 = try write("photos.part01.rar", in: directory)
        _ = try write("photos.part03.rar", in: directory)

        let inspector = StubInspector()
        let library = ArchiveLibrary(inspector: inspector)

        library.add([Archive(url: part1)])
        await library.waitForInspections()

        let callCount = await inspector.callCount
        #expect(library.items.first?.status == .failed(.missingVolumes(["photos.part02.rar"])))
        #expect(library.items.first?.missingVolumes == ["photos.part02.rar"])
        #expect(callCount == 0)
    }

    @Test("Recovery volumes are listed but never inspected")
    func recoveryVolumeIsNotInspected() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let rev = try write("photos.rev", in: directory)

        let inspector = StubInspector()
        let library = ArchiveLibrary(inspector: inspector)

        library.add([Archive(url: rev)])
        await library.waitForInspections()

        let callCount = await inspector.callCount
        #expect(library.items.count == 1)
        #expect(library.items.first?.status == .unsupported("Recovery volume"))
        #expect(callCount == 0)
    }

    @Test("Refreshing an archive re-runs the inspection")
    func refreshReinspected() async {
        let inspector = StubInspector()
        let library = ArchiveLibrary(inspector: inspector)
        let ids = library.add([Archive(url: URL(fileURLWithPath: "/tmp/example.rar"))])
        await library.waitForInspections()

        if let itemID = ids.first {
            await library.refresh(itemID: itemID)
        }

        let callCount = await inspector.callCount
        #expect(callCount == 2)
        #expect(library.items.first?.status == .inspected)
    }

    @Test("Clearing the library removes items")
    func clearsLibrary() async {
        let library = ArchiveLibrary(inspector: StubInspector())
        library.add([Archive(url: URL(fileURLWithPath: "/tmp/example.rar"))])
        await library.waitForInspections()

        library.removeAll()

        #expect(library.items.isEmpty)
    }
}
