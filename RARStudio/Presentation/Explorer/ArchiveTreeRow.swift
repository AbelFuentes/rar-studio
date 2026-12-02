import Foundation

/// One visible row of the flattened archive tree.
///
/// The tree itself is built once per inspection; only this lightweight list is
/// recomputed when a folder expands, collapses or the search query changes.
struct ArchiveTreeRow: Identifiable, Equatable {
    let node: ArchiveTreeNode
    let depth: Int
    let isExpanded: Bool
    let hasChildren: Bool

    var id: String { node.id }

    var entry: ArchiveEntry { node.entry }
}
