import Foundation
import Testing
@testable import RARStudio

@Suite("LSAROutputParser")
struct LSAROutputParserTests {
    private let parser = LSAROutputParser()
    private let archive = Archive(url: URL(fileURLWithPath: "/tmp/example.rar"))

    @Test("Parses a valid nested listing")
    func parsesNestedListing() throws {
        let inspection = try parser.parse(
            output: LSARFixture.output(LSARFixture.nestedListing),
            archive: archive,
            passwordProvided: false
        )

        #expect(inspection.entries.count == 6)
        #expect(inspection.totalFiles == 5)
        #expect(inspection.totalDirectories == 1)
        let expectedSize: Int64 = 1240 + 2400 + 3600 + 88000 + 8
        #expect(inspection.totalUncompressedSize == expectedSize)
        #expect(inspection.volumeNames == ["example.rar"])
    }

    @Test("Builds parent-child relationships and synthesizes missing folders")
    func buildsHierarchy() throws {
        let inspection = try parser.parse(
            output: LSARFixture.output(LSARFixture.nestedListing),
            archive: archive,
            passwordProvided: false
        )

        let documents = try #require(inspection.tree.first { $0.entry.path == "Documents" })
        #expect(documents.children.contains { $0.entry.path == "Documents/Images" })
        #expect(documents.children.contains { $0.entry.path == "Documents/Reports" })

        let images = try #require(documents.children.first { $0.entry.path == "Documents/Images" })
        #expect(images.children.count == 2)
        #expect(images.descendantCount == 2)

        // "Images" and "Reports" have no explicit records; the builder creates them.
        #expect(images.entry.id.hasPrefix("implicit:"))

        let photo = try #require(images.children.first { $0.entry.name == "photo1.jpg" })
        #expect(photo.entry.parentPath == "Documents/Images")
        #expect(photo.entry.uncompressedSize == 2400)
        #expect(photo.entry.compressedSize == 2100)
        #expect(photo.entry.isEncrypted)
    }

    @Test("Parses symbolic links and dates")
    func parsesLinksAndDates() throws {
        let inspection = try parser.parse(
            output: LSARFixture.output(LSARFixture.nestedListing),
            archive: archive,
            passwordProvided: false
        )

        let link = try #require(inspection.entries.first { $0.path == "link" })
        #expect(link.entryType == .symbolicLink)

        let readme = try #require(inspection.entries.first { $0.path == "readme.txt" })
        #expect(readme.modificationDate != nil)
        #expect(readme.entryType == .file)
    }

    @Test("Parses an empty archive")
    func parsesEmptyArchive() throws {
        let json = """
        {"lsarFormatVersion":2,"lsarContents":[],"lsarFormatName":"RAR","lsarProperties":{"XADVolumes":["empty.rar"]}}
        """
        let inspection = try parser.parse(
            output: LSARFixture.output(json),
            archive: archive,
            passwordProvided: false
        )

        #expect(inspection.isEmpty)
        #expect(inspection.totalFiles == 0)
        #expect(inspection.totalUncompressedSize == nil)
    }

    @Test("Handles entries without optional metadata")
    func handlesMissingMetadata() throws {
        let json = """
        {"lsarFormatVersion":2,"lsarContents":[{"XADFileName":"only.txt"}],"lsarFormatName":"RAR"}
        """
        let inspection = try parser.parse(
            output: LSARFixture.output(json),
            archive: archive,
            passwordProvided: false
        )

        let entry = try #require(inspection.entries.first)
        #expect(entry.uncompressedSize == nil)
        #expect(entry.compressedSize == nil)
        #expect(entry.modificationDate == nil)
        #expect(entry.isEncrypted == false)
        #expect(inspection.isEncrypted == false)
    }

    @Test("Rejects malformed JSON")
    func rejectsMalformedJSON() {
        let output = LSARFixture.output("{ this is not json", exitCode: 0)
        do {
            _ = try parser.parse(output: output, archive: archive, passwordProvided: false)
            Issue.record("Expected an invalidOutput error")
        } catch let error as ArchiveInspectionError {
            guard case .invalidOutput = error else {
                Issue.record("Unexpected error: \(error)")
                return
            }
        } catch {
            Issue.record("Unexpected error type: \(error)")
        }
    }

    @Test("Rejects unsupported JSON structure")
    func rejectsUnsupportedStructure() {
        let output = LSARFixture.output(#"{"lsarFormatVersion":2,"lsarContents":"nope","lsarFormatName":"RAR"}"#)
        do {
            _ = try parser.parse(output: output, archive: archive, passwordProvided: false)
            Issue.record("Expected an invalidOutput error")
        } catch let error as ArchiveInspectionError {
            guard case .invalidOutput = error else {
                Issue.record("Unexpected error: \(error)")
                return
            }
        } catch {
            Issue.record("Unexpected error type: \(error)")
        }
    }

    @Test("Detects a header-encrypted archive that needs a password")
    func detectsPasswordRequired() {
        // Real behaviour of lsar 1.10.7: exit 2, truncated JSON, message on stderr.
        let output = LSARFixture.output(
            "{\n  \"lsarFormatVersion\": 2,\n  \"lsarContents\": [",
            exitCode: 2,
            stderr: "This archive requires a password to unpack. Use the -p option to provide one.\n"
        )
        do {
            _ = try parser.parse(output: output, archive: archive, passwordProvided: false)
            Issue.record("Expected passwordRequired")
        } catch let error as ArchiveInspectionError {
            #expect(error == .passwordRequired)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test("Detects a wrong password")
    func detectsWrongPassword() {
        let json = """
        {"lsarFormatVersion":2,"lsarContents":[],"lsarError":2,"lsarFormatName":"RAR"}
        """
        do {
            _ = try parser.parse(
                output: LSARFixture.output(json, exitCode: 1),
                archive: archive,
                passwordProvided: true
            )
            Issue.record("Expected incorrectPassword")
        } catch let error as ArchiveInspectionError {
            #expect(error == .incorrectPassword)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test("Rejects non-RAR formats")
    func rejectsNonRARFormat() {
        let json = """
        {"lsarFormatVersion":2,"lsarContents":[],"lsarFormatName":"ZIP"}
        """
        do {
            _ = try parser.parse(output: LSARFixture.output(json), archive: archive, passwordProvided: false)
            Issue.record("Expected unsupportedFormat")
        } catch let error as ArchiveInspectionError {
            #expect(error == .unsupportedFormat(detected: "ZIP"))
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test("Maps an unknown archive to unsupportedFormat")
    func mapsUnknownArchive() {
        let output = LSARFixture.output(#"{"lsarFormatVersion":2,"lsarError":0}"#, exitCode: 1)
        do {
            _ = try parser.parse(output: output, archive: archive, passwordProvided: false)
            Issue.record("Expected unsupportedFormat")
        } catch let error as ArchiveInspectionError {
            #expect(error == .unsupportedFormat(detected: nil))
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test("Maps a missing file to invalidArchive")
    func mapsMissingFile() {
        let output = LSARFixture.output(#"{"lsarFormatVersion":2,"lsarError":11}"#, exitCode: 1)
        do {
            _ = try parser.parse(output: output, archive: archive, passwordProvided: false)
            Issue.record("Expected invalidArchive")
        } catch let error as ArchiveInspectionError {
            #expect(error == .invalidArchive)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test("Flags archive-level encryption")
    func flagsArchiveEncryption() throws {
        let json = """
        {"lsarFormatVersion":2,"lsarContents":[{"XADFileName":"a.txt","XADIsEncrypted":true}],"lsarFormatName":"RAR","lsarProperties":{"XADIsEncrypted":true}}
        """
        let inspection = try parser.parse(
            output: LSARFixture.output(json),
            archive: archive,
            passwordProvided: false
        )
        #expect(inspection.isEncrypted)
        #expect(inspection.entries.first?.isEncrypted == true)
    }

    @Test("Keeps identifiers unique for duplicated paths")
    func keepsIdentifiersUnique() {
        let json = """
        {"lsarFormatVersion":2,"lsarContents":[
          {"XADIndex":0,"XADFileName":"same.txt"},
          {"XADIndex":0,"XADFileName":"same.txt"}
        ],"lsarFormatName":"RAR"}
        """
        let entries = LSAROutputParser.makeEntries(
            from: (try? JSONDecoder().decode(LSARListing.self, from: Data(json.utf8)))?.contents ?? []
        )
        #expect(entries.count == 2)
        #expect(Set(entries.map(\.id)).count == 2)
    }
}
