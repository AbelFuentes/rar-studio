import Foundation
import Testing
@testable import RARStudio

@Suite("Archive tree")
struct ArchiveTreeTests {
    private let entries: [ArchiveEntry] = [
        ArchiveEntry(id: "0|Documents", path: "Documents", entryType: .directory),
        ArchiveEntry(id: "1|Documents/readme.txt", path: "Documents/readme.txt", entryType: .file),
        ArchiveEntry(id: "2|Documents/Images/photo1.jpg", path: "Documents/Images/photo1.jpg", entryType: .file),
        ArchiveEntry(id: "3|Documents/Reports/report.pdf", path: "Documents/Reports/report.pdf", entryType: .file),
        ArchiveEntry(id: "4|backup.zip", path: "backup.zip", entryType: .file)
    ]

    @Test("Builds parent-child relationships")
    func buildsParentChildRelationships() throws {
        let tree = ArchiveTreeBuilder.build(from: entries)

        #expect(tree.count == 2)
        let documents = try #require(tree.first { $0.entry.path == "Documents" })
        #expect(documents.children.count == 3)

        let images = try #require(documents.children.first { $0.entry.path == "Documents/Images" })
        #expect(images.children.first?.entry.path == "Documents/Images/photo1.jpg")
        #expect(images.children.first?.entry.parentPath == "Documents/Images")
    }

    @Test("Synthesizes folders that the archive does not list")
    func synthesizesMissingFolders() throws {
        let tree = ArchiveTreeBuilder.build(from: [
            ArchiveEntry(id: "0|a/b/c/file.txt", path: "a/b/c/file.txt", entryType: .file)
        ])

        let a = try #require(tree.first)
        #expect(a.entry.path == "a")
        #expect(a.entry.isDirectory)
        let b = try #require(a.children.first)
        let c = try #require(b.children.first)
        #expect(c.entry.path == "a/b/c")
        #expect(c.children.first?.entry.name == "file.txt")
    }

    @Test("Sorts folders before files")
    func sortsFoldersFirst() {
        let tree = ArchiveTreeBuilder.build(from: [
            ArchiveEntry(id: "0|zeta.txt", path: "zeta.txt", entryType: .file),
            ArchiveEntry(id: "1|alpha", path: "alpha", entryType: .directory)
        ])

        #expect(tree.first?.entry.isDirectory == true)
        #expect(tree.last?.entry.name == "zeta.txt")
    }

    @Test("Search keeps ancestors of matching entries")
    func searchKeepsAncestors() {
        let tree = ArchiveTreeBuilder.build(from: entries)
        let result = ArchiveTreeSearch.filter(tree, query: "photo1")

        #expect(result.matchedIDs.count == 1)
        let documents = result.nodes.first { $0.entry.path == "Documents" }
        #expect(documents != nil)
        #expect(documents?.children.contains { $0.entry.path == "Documents/Images" } == true)
        #expect(documents?.children.contains { $0.entry.path == "Documents/readme.txt" } == false)
    }

    @Test("Search matches paths and is case insensitive")
    func searchMatchesPaths() {
        let tree = ArchiveTreeBuilder.build(from: entries)

        let byPath = ArchiveTreeSearch.filter(tree, query: "documents/images")
        #expect(byPath.matchedIDs.contains { $0.contains("Images") })
        #expect(byPath.matchedIDs.contains { $0.contains("photo1") })
    }

    @Test("An empty query returns the whole tree")
    func emptyQueryReturnsEverything() {
        let tree = ArchiveTreeBuilder.build(from: entries)
        let result = ArchiveTreeSearch.filter(tree, query: "   ")
        #expect(result.nodes == tree)
        #expect(result.matchedIDs.isEmpty)
    }

    @Test("No match yields an empty result")
    func noMatches() {
        let tree = ArchiveTreeBuilder.build(from: entries)
        let result = ArchiveTreeSearch.filter(tree, query: "does-not-exist")
        #expect(result.nodes.isEmpty)
        #expect(result.matchedIDs.isEmpty)
    }

    @Test("Normalizes archive paths")
    func normalizesPaths() {
        #expect(ArchiveEntry.normalize("/Documents/file.txt") == "Documents/file.txt")
        #expect(ArchiveEntry.normalize("./Documents/") == "Documents")
        #expect(ArchiveEntry.normalize("Documents\\file.txt") == "Documents/file.txt")
        #expect(ArchiveEntry.parentPath(of: "a/b/c") == "a/b")
        #expect(ArchiveEntry.parentPath(of: "top") == nil)
    }
}
