import AppKit
import MonolithKit

/// Renames and moves files on disk, then their rows.
extension FileTreeViewController {
    /// Renames or moves, and can be undone. Paths, not nodes, because undo may come much later.
    func move(from: String, to: String, called name: String) {
        fileUndo.registerUndo(withTarget: self) { tree in
            MainActor.assumeIsolated { tree.move(from: to, to: from, called: name) }
        }
        fileUndo.setActionName(name)
        Task {
            do {
                _ = try await model.client.send(FileRename(from: from, to: to))
                showMove(from: from, to: to)
                model.moved(from: from, to: to)
            } catch {
                fileUndo.removeAllActions()
                model.present(error: error)
            }
        }
    }

    private func showMove(from: String, to: String) {
        guard let tree else { return }
        let target = to as NSString
        let node = tree.node(at: from)
        let folders = [node?.parent, tree.node(at: target.deletingLastPathComponent)]
        if let node, let folder = folders[1], folder.isFolder,
           let move = tree.move(node, to: folder, name: target.lastPathComponent) {
            if let newIndex = move.newIndex {
                outline.moveItem(at: move.oldIndex, inParent: rowItem(move.oldParent), to: newIndex, inParent: rowItem(move.newParent))
                outline.reloadItem(node)
                select(node)
            } else {
                outline.removeItems(at: IndexSet(integer: move.oldIndex), inParent: rowItem(move.oldParent), withAnimation: [])
            }
            rememberExpanded()
        }
        // The core has the last word on what is there and in which order.
        var listed: [TreeNode] = []
        for case let folder? in folders where folder.isLoaded && !listed.contains(where: { $0 === folder }) {
            listed.append(folder)
            load(folder)
        }
    }
}
