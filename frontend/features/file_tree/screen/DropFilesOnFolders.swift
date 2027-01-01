import AppKit
import MonolithKit

/// Which files may be dropped on which folder.
extension FileTreeViewController {
    /// Dropping on a file means its folder.
    func dropFolder(_ item: Any?) -> TreeNode? {
        guard let node = folderOrFile(item) else { return nil }
        return node.isFolder ? node : node.parent
    }

    func movable(into folder: TreeNode) -> [TreeNode] {
        dragged.filter { tree?.canMove($0, into: folder) == true }
    }
}
