import Foundation

/// The open folder as a tree that is read one folder at a time.
public final class TreeModel {
    public let root: TreeNode

    /// Folders that were open last time and have not appeared yet.
    var remembered: Set<String>

    /// While a name is being typed, rows must not move: changes wait here.
    public var isEditing = false

    var held: Set<String> = []

    /// Folders whose listing arrived meanwhile; only their own rows are out of date.
    var heldFolders: Set<String> = []

    var heldOverflow = false

    public init(rootPath: String, expanded: [String] = []) {
        root = TreeNode(name: rootPath, kind: .folder, parent: nil)
        root.isExpanded = true
        remembered = Set(expanded)
    }

    public func setExpanded(_ node: TreeNode, _ expanded: Bool) {
        if node.isFolder, node !== root { node.isExpanded = expanded }
    }
}
