import AppKit
import MonolithKit

/// Shows the open folder and keeps its rows up to date.
extension FileTreeViewController {
    func show(root: String?) {
        revealCount += 1
        typing = nil
        fileUndo.removeAllActions()
        tree = root.map { TreeModel(rootPath: $0, expanded: model.folderState.expandedFolders) }
        guard isViewLoaded else { return }
        showRoot()
    }

    func showRoot() {
        titleLabel.stringValue = tree.map { ($0.root.name as NSString).lastPathComponent } ?? "Files"
        titleLabel.toolTip = tree?.root.name
        emptyState.isHidden = tree != nil
        scroll.isHidden = tree == nil
        say(nil)
        outline.reloadData()
        if let tree { load(tree.root) }
    }

    func load(_ node: TreeNode) { Task { await list(node) } }

    func list(_ node: TreeNode) async {
        guard let tree, node.isInside(tree.root) else { return }
        let ticket = tree.beginListing(node)
        do {
            let answer = try await model.client.send(TreeList(path: node.path, showHidden: true))
            guard self.tree === tree, let merge = tree.apply(answer.entries, to: node, ticket: ticket) else { return }
            draw(merge, in: node)
        } catch {
            // A folder that is gone disappears when the one above it is listed.
            guard self.tree === tree, (error as? CoreError)?.code != .notFound else { return }
            say("“\((node.path as NSString).lastPathComponent)” can’t be read: \(error.localizedDescription)")
        }
    }

    func carryOut(_ refresh: TreeRefresh) {
        guard isViewLoaded else { return }
        for folder in refresh.dropped { outline.reloadItem(folder, reloadChildren: true) }
        for folder in refresh.list { load(folder) }
    }

    /// Touches only the rows that changed.
    private func draw(_ merge: TreeMerge, in folder: TreeNode) {
        if merge.needsReload || (folder !== tree?.root && !outline.isItemExpanded(folder)) {
            outline.reloadItem(rowItem(folder), reloadChildren: true)
        } else if merge.changesRows {
            outline.beginUpdates()
            outline.removeItems(at: merge.removed, inParent: rowItem(folder), withAnimation: [])
            outline.insertItems(at: merge.inserted, inParent: rowItem(folder), withAnimation: [])
            outline.endUpdates()
        }
        for node in merge.updated { outline.reloadItem(node) }
        isRestoring = true
        for node in merge.toExpand { outline.expandItem(node) }
        isRestoring = false
    }

    func rememberExpanded() {
        guard let tree, !isRestoring else { return }
        model.folderState.expandedFolders = tree.expandedPaths
    }

    /// The root has no row; the outline view calls it nil.
    func rowItem(_ node: TreeNode) -> TreeNode? { node === tree?.root ? nil : node }

    func folderOrFile(_ rowItem: Any?) -> TreeNode? { rowItem == nil ? tree?.root : rowItem as? TreeNode }
}
