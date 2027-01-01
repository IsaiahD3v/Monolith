import Foundation

/// Finds out which rows a change on disk makes out of date.
extension TreeModel {
    /// Takes in changes on disk. A changed folder stands for everything in it.
    public func changed(paths: [String], overflow: Bool) -> TreeRefresh {
        // New ignore rules can change how any row looks.
        let all = overflow || paths.contains { $0.hasSuffix("/.gitignore") }
        if isEditing {
            held.formUnion(paths)
            heldOverflow = heldOverflow || all
            return TreeRefresh()
        }
        return all ? refreshAll() : refresh(Set(paths))
    }

    /// Everything may be out of date.
    public func refreshAll() -> TreeRefresh {
        if isEditing {
            heldOverflow = true
            return TreeRefresh()
        }
        var refresh = TreeRefresh()
        refreshAll(in: root, &refresh)
        return refresh
    }

    /// The folder and every folder in it: those on show are listed, the others let go of their rows.
    func refreshAll(in node: TreeNode, _ refresh: inout TreeRefresh) {
        if node.isExpanded {
            refresh.list.append(node)
            for child in node.children where child.isFolder { refreshAll(in: child, &refresh) }
        } else if drop(node) {
            refresh.dropped.append(node)
        }
    }

    /// `folders` are out of date themselves, but not what is in their subfolders.
    func refresh(_ paths: Set<String>, folders: Set<String> = []) -> TreeRefresh {
        var refresh = TreeRefresh()
        // Sorted, so a folder comes before what is in it. Each is dealt with once.
        for path in folders.union(paths.map(Self.parentPath)).union(paths).sorted() {
            guard let node = node(at: path), node.isFolder else { continue }
            if let closed = topmostClosed(node) {
                if drop(closed) { refresh.dropped.append(closed) }
            } else if paths.contains(path) {
                refreshAll(in: node, &refresh)
            } else {
                refresh.list.append(node)
            }
        }
        var seen: Set<ObjectIdentifier> = []
        refresh.list.removeAll { !seen.insert(ObjectIdentifier($0)).inserted }
        return refresh
    }

    /// The closed folder nearest to the root that hides this folder's rows, itself included.
    private func topmostClosed(_ node: TreeNode) -> TreeNode? {
        let above = node.parent.flatMap(topmostClosed)
        return above ?? (node.isExpanded ? nil : node)
    }

    /// Lets go of the rows of a closed folder. Folders that were open inside it are remembered.
    /// Returns false if there were none.
    private func drop(_ folder: TreeNode) -> Bool {
        folder.listing &+= 1 // an answer on its way is out of date too
        guard folder.isLoaded else { return false }
        func remember(_ node: TreeNode) {
            for child in node.children where child.isFolder {
                if child.isExpanded { remembered.insert(child.path) }
                remember(child)
            }
        }
        remember(folder)
        folder.children.forEach { $0.parent = nil }
        folder.children = []
        folder.isLoaded = false
        return true
    }
}
