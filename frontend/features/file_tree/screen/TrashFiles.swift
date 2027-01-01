import AppKit
import MonolithKit

/// Moves files to the Trash, and back with Undo.
extension FileTreeViewController {
    func trashSelected() { trash(selected.map(\.path)) }

    func trash(_ paths: [String]) {
        guard let tree else { return }
        var next: TreeNode?
        for path in paths {
            do {
                var result: NSURL?
                try FileManager.default.trashItem(at: URL(fileURLWithPath: path), resultingItemURL: &result)
                if let trashed = result as URL? {
                    fileUndo.registerUndo(withTarget: self) { tree in
                        MainActor.assumeIsolated { tree.putBack(trashed, to: path) }
                    }
                    fileUndo.setActionName("Move to Trash")
                }
            } catch {
                model.present(error: error)
                continue
            }
            model.trashed(path)
            guard let node = tree.node(at: path) else { continue }
            next = tree.neighbour(of: node)
            if let (parent, index) = tree.remove(node) {
                outline.removeItems(at: IndexSet(integer: index), inParent: rowItem(parent), withAnimation: [])
            }
        }
        // Stay beside the row that went, also when the code shows another file now.
        revealCount += 1
        if let next { select(next) }
        rememberExpanded()
    }

    private func putBack(_ trashed: URL, to path: String) {
        do {
            // Fails if something else has that name by now.
            try FileManager.default.moveItem(at: trashed, to: URL(fileURLWithPath: path))
            fileUndo.registerUndo(withTarget: self) { tree in
                MainActor.assumeIsolated { tree.trash([path]) }
            }
            fileUndo.setActionName("Move to Trash")
            if let folder = tree?.node(at: (path as NSString).deletingLastPathComponent), folder.isLoaded { load(folder) }
        } catch {
            model.present(error: error)
        }
    }
}
