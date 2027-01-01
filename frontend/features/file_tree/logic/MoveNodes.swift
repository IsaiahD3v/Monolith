import Foundation

/// Moves rows and takes them out.
extension TreeModel {
    public func canMove(_ node: TreeNode, into folder: TreeNode) -> Bool {
        node !== root && !node.isDraft && folder.isFolder && !folder.isInside(node) && node.parent !== folder
    }

    /// Moves or renames a row after the file was moved. What was open inside it stays open.
    public func move(_ node: TreeNode, to folder: TreeNode, name: String) -> TreeMove? {
        guard let oldParent = node.parent, !folder.isInside(node),
              let oldIndex = oldParent.children.firstIndex(where: { $0 === node }) else { return nil }
        let oldPath = node.path + "/"
        oldParent.children.remove(at: oldIndex)
        node.name = name
        guard folder.isLoaded else {
            node.parent = nil
            return TreeMove(oldParent: oldParent, oldIndex: oldIndex, newParent: folder, newIndex: nil)
        }
        let index = folder.children.firstIndex { Self.isBefore(node, $0) } ?? folder.children.count
        folder.children.insert(node, at: index)
        node.parent = folder
        // The folders remembered in it, if it is closed, move along.
        remembered = Set(remembered.map { $0.hasPrefix(oldPath) ? node.path + "/" + $0.dropFirst(oldPath.count) : $0 })
        return TreeMove(oldParent: oldParent, oldIndex: oldIndex, newParent: folder, newIndex: index)
    }

    /// Takes a row out, for example after a move to the Trash. Returns the place it had.
    public func remove(_ node: TreeNode) -> (parent: TreeNode, index: Int)? {
        guard let parent = node.parent, let index = parent.children.firstIndex(where: { $0 === node }) else { return nil }
        parent.children.remove(at: index)
        node.parent = nil
        return (parent, index)
    }
}
