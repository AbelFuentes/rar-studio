import Foundation
import Testing
@testable import RARStudio

@Suite("Multipart archive detection")
struct ArchiveVolumeTests {
    private let directory = URL(fileURLWithPath: "/tmp/volumes", isDirectory: true)

    private func resolve(_ fileName: String, siblings: [String], isRAR: Bool = true) -> ArchiveVolumeResolution {
        ArchiveVolumeResolver.resolve(
            url: directory.appendingPathComponent(fileName),
            siblingFileNames: siblings,
            isRARArchive: isRAR
        )
    }

    // MARK: Naming

    @Test("Detects part-numbered volumes with any padding", arguments: [
        ("archive.part1.rar", 1),
        ("archive.part01.rar", 1),
        ("archive.part001.rar", 1),
        ("archive.part12.rar", 12)
    ])
    func detectsPartVolumes(fileName: String, expectedNumber: Int) throws {
        let parsed = try #require(ArchiveVolumeNaming.parse(fileName: fileName))
        #expect(parsed.setName == "archive.rar")
        #expect(parsed.volumeNumber == expectedNumber)
        #expect(parsed.isPartStyle)
        #expect(parsed.role == (expectedNumber == 1 ? .firstVolume : .continuationVolume))
    }

    @Test("Detects old-style .r00 volumes")
    func detectsLegacyVolumes() throws {
        let parsed = try #require(ArchiveVolumeNaming.parse(fileName: "archive.r00"))
        #expect(parsed.role == .continuationVolume)
        #expect(parsed.setName == "archive.rar")
        #expect(parsed.volumeNumber == 0)
    }

    @Test("Recognizes recovery volumes")
    func recognizesRecoveryVolumes() throws {
        let parsed = try #require(ArchiveVolumeNaming.parse(fileName: "archive.rev"))
        #expect(parsed.role == .recoveryVolume)
        #expect(parsed.setName == "archive.rar")
    }

    @Test("Treats .001 as ambiguous until the content is verified")
    func treatsNumericSplitAsAmbiguous() throws {
        let parsed = try #require(ArchiveVolumeNaming.parse(fileName: "archive.001"))
        #expect(parsed.role == .ambiguous)
        #expect(parsed.volumeNumber == 1)
    }

    @Test("Ignores unrelated extensions")
    func ignoresUnrelatedFiles() {
        #expect(ArchiveVolumeNaming.parse(fileName: "notes.txt") == nil)
        #expect(ArchiveVolumeNaming.parse(fileName: "backup.zip") == nil)
        #expect(ArchiveVolumeNaming.parse(fileName: "archive") == nil)
    }

    // MARK: Grouping

    @Test("Groups a complete part01/part02 set")
    func groupsPartSet() {
        let result = resolve(
            "archive.part01.rar",
            siblings: ["archive.part01.rar", "archive.part02.rar", "unrelated.txt"]
        )

        #expect(result.role == .firstVolume)
        #expect(result.volumes.count == 2)
        #expect(result.missingVolumes.isEmpty)
        #expect(result.canonicalURL.lastPathComponent == "archive.part01.rar")
    }

    @Test("Reports a gap inside a part set")
    func reportsMissingPart() {
        let result = resolve(
            "archive.part01.rar",
            siblings: ["archive.part01.rar", "archive.part03.rar"]
        )

        #expect(result.volumes.count == 2)
        #expect(result.missingVolumes == ["archive.part02.rar"])
    }

    @Test("Detects a legacy .rar + .r00 set from the .rar file")
    func detectsLegacySet() {
        let result = resolve(
            "archive.rar",
            siblings: ["archive.rar", "archive.r00", "archive.r01", "other.rar"]
        )

        #expect(result.role == .firstVolume)
        #expect(result.volumes.count == 3)
        #expect(result.missingVolumes.isEmpty)
        #expect(result.canonicalURL.lastPathComponent == "archive.rar")
    }

    @Test("Reports a gap inside a legacy set")
    func reportsMissingLegacyVolume() {
        let result = resolve(
            "archive.rar",
            siblings: ["archive.rar", "archive.r00", "archive.r02"]
        )

        #expect(result.missingVolumes == ["archive.r01"])
    }

    @Test("Selecting a continuation volume points at the first volume")
    func continuationPointsAtFirstVolume() {
        let result = resolve(
            "archive.part02.rar",
            siblings: ["archive.part01.rar", "archive.part02.rar"]
        )

        #expect(result.role == .firstVolume)
        #expect(result.canonicalURL.lastPathComponent == "archive.part01.rar")
        #expect(result.missingVolumes.isEmpty)
    }

    @Test("A .r00 selection resolves to the .rar first volume")
    func legacyContinuationResolvesToRAR() {
        let result = resolve(
            "archive.r01",
            siblings: ["archive.rar", "archive.r00", "archive.r01"]
        )

        #expect(result.role == .firstVolume)
        #expect(result.canonicalURL.lastPathComponent == "archive.rar")
        #expect(result.volumes.count == 3)
    }

    @Test("Recovery volumes are never inspected on their own")
    func recoveryVolumeIsNotInspectable() {
        let result = resolve(
            "archive.rev",
            siblings: ["archive.rar", "archive.r00", "archive.rev"]
        )

        #expect(result.role == .recoveryVolume)
        #expect(result.role.isInspectable == false)
    }

    @Test("Does not group unrelated archives that share a folder")
    func doesNotGroupUnrelatedArchives() {
        let result = resolve(
            "photos.rar",
            siblings: ["photos.rar", "videos.rar", "videos.r00"]
        )

        #expect(result.role == .singleArchive)
        #expect(result.volumes.map(\.lastPathComponent) == ["photos.rar"])
    }

    @Test("A .001 file that is not RAR content stays unknown")
    func numericSplitWithoutRARSignatureStaysUnknown() {
        let result = resolve("archive.001", siblings: ["archive.001", "archive.002"], isRAR: false)

        #expect(result.role == .ambiguous)
        #expect(result.volumes.count == 1)
    }

    @Test("A .001 file with a RAR signature is treated as a volume set")
    func numericSplitWithRARSignatureIsRecognized() {
        let result = resolve("archive.001", siblings: ["archive.001", "archive.002"], isRAR: true)

        #expect(result.role == .firstVolume)
        #expect(result.volumes.count == 2)
        #expect(result.missingVolumes.isEmpty)
    }
}
