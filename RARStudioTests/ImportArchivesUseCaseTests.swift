import Foundation
import Testing
@testable import RARStudio

@Suite("ImportArchivesUseCase")
struct ImportArchivesUseCaseTests {
    private let useCase = ImportArchivesUseCase()

    @Test("Accepts RAR, REV and old-style split volumes")
    func acceptsSupportedExtensions() {
        let urls = [
            URL(fileURLWithPath: "/tmp/Photos.rar"),
            URL(fileURLWithPath: "/tmp/Backup.RAR"),
            URL(fileURLWithPath: "/tmp/Movie.part1.rar"),
            URL(fileURLWithPath: "/tmp/Set.r00"),
            URL(fileURLWithPath: "/tmp/Archive.rev")
        ]

        let archives = useCase(urls)

        #expect(archives.count == urls.count)
        #expect(archives.map(\.displayName) == urls.map(\.lastPathComponent))
    }

    @Test("Rejects files that are not RAR archives")
    func rejectsUnsupportedExtensions() {
        let urls = [
            URL(fileURLWithPath: "/tmp/Photos.zip"),
            URL(fileURLWithPath: "/tmp/notes.txt"),
            URL(fileURLWithPath: "/tmp/Disk.dmg"),
            URL(fileURLWithPath: "/tmp/rara")
        ]

        #expect(useCase(urls).isEmpty)
    }

    @Test("Removes duplicate selections")
    func removesDuplicates() {
        let url = URL(fileURLWithPath: "/tmp/Photos.rar")

        #expect(useCase([url, url]).count == 1)
    }

    @Test("Preserves the order of the selection")
    func preservesOrder() {
        let urls = [
            URL(fileURLWithPath: "/tmp/First.rar"),
            URL(fileURLWithPath: "/tmp/Second.rar"),
            URL(fileURLWithPath: "/tmp/Third.rar")
        ]

        #expect(useCase(urls).map(\.displayName) == ["First.rar", "Second.rar", "Third.rar"])
    }
}
