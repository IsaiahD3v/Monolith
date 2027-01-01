import Foundation

/// Takes in the list of a folder and keeps the order.
extension TreeModel {
    /// Call before asking the core for a folder; pass the ticket back with the answer.
    public func beginListing(_ node: TreeNode) -> UInt32 {
        node.listing &+= 1
        return node.listing
    }

    /// Merges a listing into the folder. Returns nil if the answer is out of date, or if a name
    /// is being typed; the folder is then listed again after `endEditing`.
    public func apply(_ entries: [TreeEntry], to folder: TreeNode, ticket: UInt32) -> TreeMerge? {
        guard ticket == folder.listing, folder.isInside(root) else { return nil }
        if isEditing {
            heldFolders.insert(folder.path)
            return nil
        }
        var merge = TreeMerge()
        var old: [String: (index: Int, node: TreeNode)] = [:]
        for (index, node) in folder.children.enumerated() { old[node.name] = (index, node) }

        var children: [TreeNode] = []
        children.reserveCapacity(entries.count)
        var keptIndexes = IndexSet()
        var lastKept = -1
        for (index, entry) in entries.enumerated() {
            let kind = entry.nodeKind
            let isLink = entry.kind == .symlink
            // A file that became a folder is a new row, and so is the reverse.
            if let (oldIndex, node) = old[entry.name], node.isFolder == entry.isFolder {
                old[entry.name] = nil
                if node.kind != kind || node.isLink != isLink || node.isIgnored != entry.ignored {
                    node.kind = kind
                    node.isLink = isLink
                    node.isIgnored = entry.ignored
                    merge.updated.append(node)
                }
                if oldIndex < lastKept { merge.needsReload = true }
                lastKept = max(lastKept, oldIndex)
                keptIndexes.insert(oldIndex)
                children.append(node)
            } else {
                let node = TreeNode(name: entry.name, kind: kind, parent: folder)
                node.isLink = isLink
                node.isIgnored = entry.ignored
                merge.inserted.insert(index)
                children.append(node)
            }
        }
        for (index, node) in folder.children.enumerated() where !keptIndexes.contains(index) {
            merge.removed.insert(index)
            node.parent = nil
        }
        folder.children = children
        folder.isLoaded = true

        takeRemembered(in: folder, &merge)
        return merge
    }

    /// Finds the remembered folders among new rows, and forgets those that are gone.
    private func takeRemembered(in folder: TreeNode, _ merge: inout TreeMerge) {
        guard !remembered.isEmpty else { return }
        let prefix = folder.path.hasSuffix("/") ? folder.path : folder.path + "/"
        let below = remembered.filter { $0.hasPrefix(prefix) }
        guard !below.isEmpty else { return }
        var folders: [String: TreeNode] = [:]
        for child in folder.children where child.isFolder { folders[child.name] = child }
        for path in below {
            let rest = path.dropFirst(prefix.count)
            let name = String(rest.prefix { $0 != "/" })
            guard let child = folders[name] else {
                remembered.remove(path)
                continue
            }
            if name.count == rest.count {
                remembered.remove(path)
                if !child.isExpanded { merge.toExpand.append(child) }
            }
        }
    }

    /// Folders first, then names without regard to case, with numbers in order.
    static func isBefore(_ a: TreeNode, _ b: TreeNode) -> Bool {
        if a.isFolder != b.isFolder { return a.isFolder }
        let order = a.name.compare(b.name, options: [.caseInsensitive, .numeric])
        return order == .orderedSame ? a.name < b.name : order == .orderedAscending
    }
}
