import AppKit
import MonolithKit

/// The menu of a row.
extension FileTreeViewController: NSMenuDelegate, NSMenuItemValidation {
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        guard tree != nil else { return }
        let clicked = outline.clickedRow
        let rows = outline.selectedRowIndexes
        let nodes = clicked < 0 ? [] : self.nodes(in: rows.contains(clicked) ? rows : IndexSet(integer: clicked))
        func add(_ title: String, _ action: Selector) {
            let entry = NSMenuItem(title: title, action: action, keyEquivalent: "")
            entry.target = self
            entry.representedObject = nodes
            menu.addItem(entry)
        }
        add("New File", #selector(menuNewFile))
        add("New Folder", #selector(menuNewFolder))
        menu.addItem(.separator())
        if nodes.count == 1 {
            add("Rename", #selector(menuRename))
            add("Duplicate", #selector(menuDuplicate))
        }
        if !nodes.isEmpty {
            add("Move to Trash", #selector(menuTrash))
            menu.addItem(.separator())
        }
        add("Copy Path", #selector(menuCopyPath))
        add("Reveal in Finder", #selector(menuReveal))
        add("Open in Terminal", #selector(menuTerminal))
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        switch menuItem.action {
        case #selector(undo(_:)):
            menuItem.title = fileUndo.undoMenuItemTitle
            return typing == nil && fileUndo.canUndo // not while a name is being typed
        case #selector(redo(_:)):
            menuItem.title = fileUndo.redoMenuItemTitle
            return typing == nil && fileUndo.canRedo
        default:
            return true
        }
    }

    /// Empty space below the rows stands for the open folder.
    func nodes(of sender: Any?) -> [TreeNode] {
        let nodes = (sender as? NSMenuItem)?.representedObject as? [TreeNode] ?? []
        return nodes.isEmpty ? [tree?.root].compactMap { $0 } : nodes
    }

    private func chooseForMenu(_ sender: Any?) {
        guard let node = nodes(of: sender).first else { return }
        if node === tree?.root { outline.deselectAll(nil) } else { select(node) }
    }

    @objc private func menuNewFile(_ sender: Any?) {
        chooseForMenu(sender)
        create(isFolder: false)
    }

    @objc private func menuNewFolder(_ sender: Any?) {
        chooseForMenu(sender)
        create(isFolder: true)
    }

    @objc private func menuRename(_ sender: Any?) {
        if let node = nodes(of: sender).first { beginTyping(.rename(node), in: node) }
    }

    @objc private func menuDuplicate(_ sender: Any?) {
        if let node = nodes(of: sender).first { duplicate(node) }
    }

    @objc private func menuTrash(_ sender: Any?) { trash(nodes(of: sender).map(\.path)) }

    @objc private func menuCopyPath(_ sender: Any?) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(nodes(of: sender).map(\.path).joined(separator: "\n"), forType: .string)
    }

    @objc private func menuReveal(_ sender: Any?) {
        NSWorkspace.shared.activateFileViewerSelecting(nodes(of: sender).map { URL(fileURLWithPath: $0.path) })
    }

    @objc private func menuTerminal(_ sender: Any?) {
        guard let node = nodes(of: sender).first else { return }
        model.openShell(cwd: node.isFolder ? node.path : node.parent?.path)
    }
}
