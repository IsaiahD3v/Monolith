import AppKit
import MonolithKit

/// Selects rows and opens what is clicked.
extension FileTreeViewController {
    /// Opens the folders above a file and selects it. Scrolls only if it isn't on show.
    func reveal(path: String) {
        guard isViewLoaded, let tree, typing == nil else { return }
        revealCount += 1
        let count = revealCount
        guard let names = tree.names(to: path), !names.isEmpty else {
            outline.deselectAll(nil)
            return
        }
        Task {
            var node = tree.root
            for name in names {
                // Listed before it is opened, so that opening it doesn't list it a second time.
                if node.needsListing { await list(node) }
                guard count == revealCount, self.tree === tree, typing == nil else { return }
                if node !== tree.root { outline.expandItem(node) }
                guard let child = node.children.first(where: { $0.name == name }) else { return }
                node = child
            }
            select(node)
        }
    }

    func select(_ node: TreeNode) {
        let row = outline.row(forItem: node)
        guard row >= 0 else { return }
        if outline.selectedRowIndexes != IndexSet(integer: row) {
            outline.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
        }
        outline.scrollRowToVisible(row)
    }

    var selected: [TreeNode] { nodes(in: outline.selectedRowIndexes) }

    func nodes(in rows: IndexSet) -> [TreeNode] {
        outermost(rows.compactMap { outline.item(atRow: $0) as? TreeNode })
    }

    /// What is inside a chosen folder goes with it.
    func outermost(_ nodes: [TreeNode]) -> [TreeNode] {
        nodes.filter { node in !nodes.contains { $0 !== node && node.isInside($0) } }
    }

    @objc func clicked() {
        guard outline.clickedRow >= 0, let node = outline.item(atRow: outline.clickedRow) as? TreeNode else { return }
        if let event = NSApp.currentEvent {
            // Extending the selection, or the second click of two, opens nothing.
            guard !event.modifierFlags.contains(.command), !event.modifierFlags.contains(.shift) else { return }
            if event.type == .leftMouseUp, event.clickCount > 1 { return }
        }
        open(node)
    }

    func openSelected() {
        if let node = selected.first { open(node) }
    }

    func open(_ node: TreeNode) {
        switch node.kind {
        case .folder:
            if outline.isItemExpanded(node) { outline.collapseItem(node) } else { outline.expandItem(node) }
        case .file:
            if let onOpenFile { onOpenFile(node.path) } else { model.openFile(node.path) }
        case .brokenLink:
            say("“\(node.name)” points to something that isn’t there.")
        }
    }

    func say(_ text: String?) {
        message.stringValue = text ?? ""
        message.isHidden = text == nil
        guard let scrollToBottom, let scrollToMessage else { return }
        NSLayoutConstraint.deactivate([text == nil ? scrollToMessage : scrollToBottom])
        NSLayoutConstraint.activate([text == nil ? scrollToBottom : scrollToMessage])
    }
}
