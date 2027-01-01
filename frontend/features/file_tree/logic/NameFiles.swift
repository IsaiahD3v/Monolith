import Foundation

/// Typing a name: is it allowed, and what does a copy get called?
extension TreeModel {
    public func beginEditing() { isEditing = true }

    /// Returns what changed while a name was being typed.
    public func endEditing() -> TreeRefresh {
        isEditing = false
        defer {
            held = []
            heldFolders = []
            heldOverflow = false
        }
        return heldOverflow ? refreshAll() : refresh(held, folders: heldFolders)
    }

    public func problem(with name: String, in folder: TreeNode, except node: TreeNode? = nil) -> NameProblem? {
        if name.trimmingCharacters(in: .whitespaces).isEmpty { return .empty }
        if name.contains("/") { return .slash }
        if name == "." || name == ".." || name.contains("\0") { return .reserved }
        // The Mac's file system usually ignores case.
        if let other = folder.children.first(where: {
            $0 !== node && !$0.isDraft && $0.name.compare(name, options: .caseInsensitive) == .orderedSame
        }) { return .exists(other.name) }
        return nil
    }

    /// “notes copy.txt”, “notes copy 2.txt” and so on, as in Finder.
    public func copyName(of node: TreeNode) -> String {
        let dot = node.isFolder ? nil : node.name.dropFirst().lastIndex(of: ".")
        let stem = dot.map { String(node.name[..<$0]) } ?? node.name
        let ending = dot.map { String(node.name[$0...]) } ?? ""
        let taken = Set((node.parent?.children ?? []).map { $0.name.lowercased() })
        var number = 1
        while true {
            let name = stem + (number == 1 ? " copy" : " copy \(number)") + ending
            if !taken.contains(name.lowercased()) { return name }
            number += 1
        }
    }

    /// Adds an empty row to type a new name in. Call `removeDraft` when typing ends.
    public func insertDraft(in folder: TreeNode, isFolder: Bool) -> (node: TreeNode, index: Int) {
        let node = TreeNode(name: "", kind: isFolder ? .folder : .file, isDraft: true, parent: folder)
        let index = isFolder ? 0 : (folder.children.firstIndex { !$0.isFolder } ?? folder.children.count)
        folder.children.insert(node, at: index)
        return (node, index)
    }

    /// Returns the place the row had.
    public func removeDraft(_ node: TreeNode) -> Int? {
        guard node.isDraft, let folder = node.parent,
              let index = folder.children.firstIndex(where: { $0 === node }) else { return nil }
        folder.children.remove(at: index)
        node.parent = nil
        return index
    }
}
