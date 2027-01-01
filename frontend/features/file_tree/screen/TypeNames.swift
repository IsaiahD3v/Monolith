import AppKit
import MonolithKit

/// Typing a name for a new file, or a new name for an old one.
extension FileTreeViewController: NSTextFieldDelegate {
    func newFile() { create(isFolder: false) }
    func newFolder() { create(isFolder: true) }

    func renameSelected() {
        if let node = selected.first { beginTyping(.rename(node), in: node) }
    }

    func create(isFolder: Bool) {
        guard isViewLoaded, let tree, typing == nil else { return }
        let chosen = selected.first
        let folder = chosen.map { $0.isFolder ? $0 : $0.parent ?? tree.root } ?? tree.root
        Task {
            if folder.needsListing { await list(folder) }
            guard self.tree === tree, typing == nil, folder.isLoaded else { return }
            if folder !== tree.root { outline.expandItem(folder) }
            tree.beginEditing()
            let draft = tree.insertDraft(in: folder, isFolder: isFolder)
            outline.insertItems(at: IndexSet(integer: draft.index), inParent: rowItem(folder), withAnimation: [])
            beginTyping(.create(draft.node, isFolder: isFolder), in: draft.node)
        }
    }

    func beginTyping(_ what: Typing, in node: TreeNode) {
        guard typing == nil, let tree else { return }
        tree.beginEditing()
        typing = what
        let row = outline.row(forItem: node)
        if row >= 0 { outline.scrollRowToVisible(row) }
        guard row >= 0, let cell = outline.view(atColumn: 0, row: row, makeIfNecessary: true) as? TreeCellView else {
            endTyping(keep: false, focusTree: false)
            return
        }
        cell.label.stringValue = node.name
        cell.setTyping(true)
        cell.label.delegate = self
        view.window?.makeFirstResponder(cell.label)
        // The name without its ending, as in Finder.
        let name = node.name as NSString
        let stem = node.isFolder ? name.length : (name.deletingPathExtension as NSString).length
        cell.label.currentEditor()?.selectedRange = NSRange(location: 0, length: stem)
    }

    private func typedNode() -> (node: TreeNode, cell: TreeCellView)? {
        let node: TreeNode
        switch typing {
        case .rename(let it), .create(let it, _): node = it
        case nil: return nil
        }
        let row = outline.row(forItem: node)
        guard row >= 0, let cell = outline.view(atColumn: 0, row: row, makeIfNecessary: false) as? TreeCellView else { return nil }
        return (node, cell)
    }

    private func typedProblem() -> NameProblem? {
        guard let (node, cell) = typedNode(), let tree, let folder = node.parent else { return nil }
        return tree.problem(with: cell.label.stringValue, in: folder, except: node)
    }

    /// Ends typing and, if the name is good and `keep` is true, does what was asked for.
    private func endTyping(keep: Bool, focusTree: Bool) {
        guard let tree, let what = typing else { return }
        let typed = typedNode()
        let name = typed?.cell.label.stringValue ?? ""
        let isGood = keep && typed != nil && typedProblem() == nil
        typing = nil
        // This ends the field's own editing, which must come before its text is put back.
        if focusTree { view.window?.makeFirstResponder(outline) }
        say(nil)
        switch what {
        case .rename(let node):
            typed?.cell.show(node)
            if isGood, name != node.name, let folder = node.parent {
                move(from: node.path, to: join(folder.path, name), called: "Rename")
            }
        case .create(let draft, let isFolder):
            if let folder = draft.parent, let index = tree.removeDraft(draft) {
                outline.removeItems(at: IndexSet(integer: index), inParent: rowItem(folder), withAnimation: [])
                if isGood { create(join(folder.path, name), isFolder: isFolder, in: folder) }
            }
        }
        carryOut(tree.endEditing())
    }

    func join(_ folder: String, _ name: String) -> String {
        (folder as NSString).appendingPathComponent(name)
    }

    func controlTextDidChange(_ obj: Notification) {
        let problem = typedProblem()
        // Nothing typed yet is no reason to complain.
        say(problem == .empty ? nil : problem?.message)
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        switch commandSelector {
        case #selector(NSResponder.insertNewline(_:)):
            if let problem = typedProblem() {
                say(problem.message)
                NSSound.beep()
            } else {
                endTyping(keep: true, focusTree: true)
            }
            return true
        case #selector(NSResponder.cancelOperation(_:)):
            endTyping(keep: false, focusTree: true)
            return true
        default:
            return false
        }
    }

    /// The focus went elsewhere: a good name is kept, a bad one dropped.
    /// Done a moment later, when the field has finished.
    func controlTextDidEndEditing(_ obj: Notification) {
        guard typing != nil else { return }
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated { self?.endTyping(keep: true, focusTree: false) }
        }
    }
}
