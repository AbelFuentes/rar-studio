import Foundation

/// One node of the archive's folder tree.
struct ArchiveTreeNode: Identifiable, Equatable, Hashable, Sendable {
    let entry: ArchiveEntry
    var children: [ArchiveTreeNode]

    var id: String { entry.id }
    var isDirectory: Bool { entry.isDirectory }
    var hasChildren: Bool { !children.isEmpty }

    /// Number of entries below this node, excluding itself.
    var descendantCount: Int {
        children.reduce(children.count) { $0 + $1.descendantCount }
    }
}

/// Builds a hierarchy from the flat entry list produced by `lsar`.
///
/// Archives do not always contain explicit directory records, so missing parent
/// folders are synthesized from the entry paths instead of dropping the file.
enum ArchiveTreeBuilder {
    static func build(from entries: [ArchiveEntry]) -> [ArchiveTreeNode] {
        guard !entries.isEmpty else { return [] }

        var seenPaths = Set<String>()
        var allEntries: [String: ArchiveEntry] = [:]
        var order: [String] = []

        func insert(_ entry: ArchiveEntry) {
            guard !entry.path.isEmpty, !seenPaths.contains(entry.path) else { return }
            seenPaths.insert(entry.path)
            allEntries[entry.path] = entry
            order.append(entry.path)
        }

        for entry in entries {
            var ancestors: [String] = []
            var parent = entry.parentPath
            while let current = parent {
                ancestors.append(current)
                parent = ArchiveEntry.parentPath(of: current)
            }

            for ancestor in ancestors.reversed() where !seenPaths.contains(ancestor) {
                insert(ArchiveEntry(id: "implicit:\(ancestor)", path: ancestor, entryType: .directory))
            }

            insert(entry)
        }

        final class Node {
            let entry: ArchiveEntry
            var children: [Node] = []
            init(entry: ArchiveEntry) { self.entry = entry }
        }

        var nodes: [String: Node] = [:]
        for path in order {
            guard let entry = allEntries[path] else { continue }
            nodes[path] = Node(entry: entry)
        }

        var roots: [Node] = []
        for path in order {
            guard let node = nodes[path] else { continue }
            if let parentPath = node.entry.parentPath, let parent = nodes[parentPath], parent !== node {
                parent.children.append(node)
            } else {
                roots.append(node)
            }
        }

        func sortNodes(_ nodes: [Node]) -> [Node] {
            nodes.sorted { first, second in
                if first.entry.isDirectory != second.entry.isDirectory {
                    return first.entry.isDirectory
                }
                return first.entry.name.localizedStandardCompare(second.entry.name) == .orderedAscending
            }
        }

        func convert(_ node: Node) -> ArchiveTreeNode {
            ArchiveTreeNode(entry: node.entry, children: sortNodes(node.children).map(convert))
        }

        return sortNodes(roots).map(convert)
    }
}

/// Filters a tree for the search field while keeping ancestors of matches.
enum ArchiveTreeSearch {
    struct Result: Equatable {
        var nodes: [ArchiveTreeNode]
        var matchedIDs: Set<String>

        static let empty = Result(nodes: [], matchedIDs: [])
    }

    static func filter(_ nodes: [ArchiveTreeNode], query: String) -> Result {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return Result(nodes: nodes, matchedIDs: [])
        }

        var matchedIDs = Set<String>()

        func filter(_ node: ArchiveTreeNode) -> ArchiveTreeNode? {
            let children = node.children.compactMap(filter)
            let isMatch = node.entry.name.localizedCaseInsensitiveContains(trimmed)
                || node.entry.path.localizedCaseInsensitiveContains(trimmed)
            if isMatch {
                matchedIDs.insert(node.id)
                return node
            }
            guard !children.isEmpty else { return nil }
            var copy = node
            copy.children = children
            return copy
        }

        let filtered = nodes.compactMap(filter)
        return Result(nodes: filtered, matchedIDs: matchedIDs)
    }
}
