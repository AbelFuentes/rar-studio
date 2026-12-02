import Foundation
import Observation

/// Presentation state for the Archive Explorer.
///
/// Owns selection, expansion, search and the flattened row list. Archive data and
/// inspection execution belong to `ArchiveLibrary`.
@MainActor
@Observable
final class ExplorerViewModel {
    let library: ArchiveLibrary

    private(set) var selectedItemID: UUID?
    private(set) var selectedEntryID: String?
    private(set) var rows: [ArchiveTreeRow] = []
    private(set) var matchedIDs: Set<String> = []
    private(set) var matchCount = 0

    var searchQuery = ""
    var isPasswordPromptPresented = false
    var passwordErrorMessage: String?

    private var expandedIDs: Set<String> = []
    private var loadedInspectionID: UUID?

    init(library: ArchiveLibrary) {
        self.library = library
    }

    // MARK: - Derived state

    var items: [ArchiveLibrary.Item] { library.items }

    var selectedItem: ArchiveLibrary.Item? {
        guard let id = selectedItemID else { return nil }
        return library.item(id: id)
    }

    var inspection: ArchiveInspection? { selectedItem?.inspection }

    var selectedEntry: ArchiveEntry? {
        guard let selectedEntryID, let inspection else { return nil }
        return inspection.entries.first { $0.id == selectedEntryID }
    }

    var isSearching: Bool {
        !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var entryCountDescription: String {
        guard let inspection else { return "No entries" }
        if isSearching {
            return "\(matchCount) of \(inspection.entries.count) entries"
        }
        return inspection.entryCountDescription
    }

    // MARK: - Selection and synchronisation

    func select(itemID: UUID?) {
        guard itemID != selectedItemID else { return }
        selectedItemID = itemID
        selectedEntryID = nil
        searchQuery = ""
        expandedIDs = []
        loadedInspectionID = nil
        rows = []
        synchronize()
    }

    func selectEntry(_ id: String?) {
        selectedEntryID = id
    }

    /// Keeps the view consistent with the library after imports, inspections or
    /// failures. Cheap to call on every relevant change.
    func synchronize() {
        if let selectedItemID, library.item(id: selectedItemID) != nil {
            // Selection still valid.
        } else {
            selectedItemID = library.items.first?.id
            selectedEntryID = nil
            expandedIDs = []
            loadedInspectionID = nil
            rows = []
        }

        guard let item = selectedItem else {
            rows = []
            return
        }

        guard let inspection = item.inspection else {
            rows = []
            matchedIDs = []
            matchCount = 0
            loadedInspectionID = nil
            return
        }

        if loadedInspectionID != inspection.id {
            loadedInspectionID = inspection.id
            expandedIDs = Set(inspection.tree.filter(\.isDirectory).map(\.id))
            selectedEntryID = inspection.entries.contains(where: { $0.id == selectedEntryID }) ? selectedEntryID : nil
            rebuildRows()
        } else if rows.isEmpty, !inspection.isEmpty, !isSearching, !expandedIDs.isEmpty {
            rebuildRows()
        }
    }

    func refreshSelected() async {
        guard let id = selectedItemID else { return }
        await library.refresh(itemID: id)
        loadedInspectionID = nil
        synchronize()
        loadedInspectionID = library.item(id: id)?.inspection?.id
    }

    // MARK: - Expansion

    func toggleExpanded(_ nodeID: String) {
        if expandedIDs.contains(nodeID) {
            expandedIDs.remove(nodeID)
        } else {
            expandedIDs.insert(nodeID)
        }
        rebuildRows()
    }

    func expandAll() {
        guard let inspection else { return }
        var ids = Set<String>()
        func collect(_ nodes: [ArchiveTreeNode]) {
            for node in nodes where node.hasChildren {
                ids.insert(node.id)
                collect(node.children)
            }
        }
        collect(inspection.tree)
        expandedIDs = ids
        rebuildRows()
    }

    func collapseAll() {
        expandedIDs = []
        rebuildRows()
    }

    // MARK: - Search

    func applySearch() {
        rebuildRows()
    }

    func clearSearch() {
        searchQuery = ""
        rebuildRows()
    }

    // MARK: - Password

    func requestPassword() {
        passwordErrorMessage = nil
        isPasswordPromptPresented = true
    }

    /// The password is handed to the library and then dropped: it is never
    /// stored, logged or displayed after submission.
    func submitPassword(_ password: String) {
        guard let id = selectedItemID else { return }
        isPasswordPromptPresented = false
        passwordErrorMessage = nil

        Task {
            await library.inspect(itemID: id, password: password)

            if case .failed(.incorrectPassword) = library.item(id: id)?.status {
                passwordErrorMessage = "That password did not work. Try again."
                isPasswordPromptPresented = true
            }
        }
    }

    func cancelPasswordPrompt() {
        isPasswordPromptPresented = false
        passwordErrorMessage = nil
    }

    // MARK: - Row building

    private func rebuildRows() {
        guard let inspection else {
            rows = []
            matchedIDs = []
            matchCount = 0
            return
        }

        var built: [ArchiveTreeRow] = []

        if isSearching {
            let result = ArchiveTreeSearch.filter(inspection.tree, query: searchQuery)
            matchedIDs = result.matchedIDs
            matchCount = result.matchedIDs.count
            append(nodes: result.nodes, depth: 0, forceExpanded: true, into: &built)
        } else {
            matchedIDs = []
            matchCount = inspection.entries.count
            append(nodes: inspection.tree, depth: 0, forceExpanded: false, into: &built)
        }

        rows = built
    }

    private func append(nodes: [ArchiveTreeNode], depth: Int, forceExpanded: Bool, into rows: inout [ArchiveTreeRow]) {
        for node in nodes {
            let expanded = node.hasChildren && (forceExpanded || expandedIDs.contains(node.id))
            rows.append(ArchiveTreeRow(node: node, depth: depth, isExpanded: expanded, hasChildren: node.hasChildren))
            if expanded {
                append(nodes: node.children, depth: depth + 1, forceExpanded: forceExpanded, into: &rows)
            }
        }
    }

    // MARK: - Preview data

    /// Sample state for SwiftUI previews; never used at runtime.
    static func preview() -> ExplorerViewModel {
        ExplorerViewModel(library: ArchiveLibrary(inspector: DemoInspector()))
    }
}

/// Preview-only inspector that returns a small representative tree.
private struct DemoInspector: ArchiveInspecting {
    func inspect(_ archive: Archive, password: String?) async throws -> ArchiveInspection {
        let entries = [
            ArchiveEntry(id: "0|Documents", path: "Documents", entryType: .directory),
            ArchiveEntry(id: "1|Documents/readme.txt", path: "Documents/readme.txt", entryType: .file, uncompressedSize: 1240, compressedSize: 620),
            ArchiveEntry(id: "2|Documents/Images", path: "Documents/Images", entryType: .directory),
            ArchiveEntry(id: "3|Documents/Images/photo1.jpg", path: "Documents/Images/photo1.jpg", entryType: .file, uncompressedSize: 2_400_000, compressedSize: 2_100_000),
            ArchiveEntry(id: "4|Documents/Reports", path: "Documents/Reports", entryType: .directory),
            ArchiveEntry(id: "5|Documents/Reports/report.pdf", path: "Documents/Reports/report.pdf", entryType: .file, uncompressedSize: 88_000, compressedSize: 41_000)
        ]
        return ArchiveInspection(archive: archive, entries: entries, volumeNames: [archive.displayName])
    }
}
