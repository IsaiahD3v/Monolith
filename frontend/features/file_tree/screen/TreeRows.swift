import AppKit
import MonolithKit

/// What the rows of the tree show.
extension FileTreeViewController: NSOutlineViewDataSource, NSOutlineViewDelegate {
    func outlineView(_ outlineView: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int {
        folderOrFile(item)?.children.count ?? 0
    }

    func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any {
        folderOrFile(item)!.children[index] // asked only for the rows counted above
    }

    func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool {
        guard let node = item as? TreeNode else { return false }
        return node.isFolder && !node.isDraft
    }

    func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView? {
        guard let node = item as? TreeNode else { return nil }
        let cell = outlineView.makeView(withIdentifier: TreeCellView.id, owner: nil) as? TreeCellView ?? TreeCellView()
        cell.show(node)
        return cell
    }

    func outlineView(_ outlineView: NSOutlineView, rowViewForItem item: Any) -> NSTableRowView? { TreeRowView() }

    func outlineView(_ outlineView: NSOutlineView, typeSelectStringFor tableColumn: NSTableColumn?, item: Any) -> String? {
        (item as? TreeNode)?.name
    }

    func outlineViewItemDidExpand(_ notification: Notification) {
        guard let node = notification.userInfo?["NSObject"] as? TreeNode else { return }
        tree?.setExpanded(node, true)
        rememberExpanded()
        if node.needsListing { load(node) }
    }

    func outlineViewItemDidCollapse(_ notification: Notification) {
        guard let node = notification.userInfo?["NSObject"] as? TreeNode else { return }
        tree?.setExpanded(node, false)
        rememberExpanded()
    }

    func outlineView(_ outlineView: NSOutlineView, pasteboardWriterForItem item: Any) -> NSPasteboardWriting? {
        guard typing == nil, let node = item as? TreeNode else { return nil }
        return NSURL(fileURLWithPath: node.path)
    }

    func outlineView(_ outlineView: NSOutlineView, draggingSession session: NSDraggingSession,
                     willBeginAt screenPoint: NSPoint, forItems draggedItems: [Any]) {
        let nodes = draggedItems.compactMap { $0 as? TreeNode }
        dragged = outermost(nodes)
    }

    func outlineView(_ outlineView: NSOutlineView, draggingSession session: NSDraggingSession,
                     endedAt screenPoint: NSPoint, operation: NSDragOperation) {
        dragged = []
    }

    func outlineView(_ outlineView: NSOutlineView, validateDrop info: NSDraggingInfo,
                     proposedItem item: Any?, proposedChildIndex index: Int) -> NSDragOperation {
        guard info.draggingSource as? NSOutlineView === outline, let folder = dropFolder(item),
              movable(into: folder).isEmpty == false else { return [] }
        outlineView.setDropItem(rowItem(folder), dropChildIndex: NSOutlineViewDropOnItemIndex)
        return .move
    }

    func outlineView(_ outlineView: NSOutlineView, acceptDrop info: NSDraggingInfo, item: Any?, childIndex index: Int) -> Bool {
        guard let folder = dropFolder(item) else { return false }
        let nodes = movable(into: folder)
        for node in nodes { move(from: node.path, to: join(folder.path, node.name), called: "Move") }
        return !nodes.isEmpty
    }
}
