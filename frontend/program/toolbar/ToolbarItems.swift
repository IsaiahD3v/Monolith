import AppKit
import MonolithKit

/// Which buttons are in the toolbar, and how they look.
extension MainToolbar: NSToolbarDelegate {
    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [Self.tree, Self.open, Self.newFile, .flexibleSpace, Self.path, .flexibleSpace, Self.run, Self.paneSwitches]
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        toolbarDefaultItemIdentifiers(toolbar)
    }

    func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier itemIdentifier: NSToolbarItem.Identifier,
                 willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        let item = NSToolbarItem(itemIdentifier: itemIdentifier)
        item.autovalidates = false
        switch itemIdentifier {
        case Self.tree: button(item, "File Tree", "File Tree (⌘T)", "point.3.connected.trianglepath.dotted", #selector(switchTree))
        case Self.open:
            button(item, "Open", "Open a folder (⌘O)", "folder", #selector(openClicked))
            item.isHidden = hasFolder
        case Self.newFile: button(item, "New File", "New file (⌘N)", "doc.badge.plus", #selector(newFileClicked))
        case Self.path:
            item.label = "Path"
            item.view = pathControl
            item.visibilityPriority = .user // the last to go when there is no room
        case Self.run:
            item.label = "Run"
            item.view = runButton
            item.visibilityPriority = .high
        case Self.paneSwitches:
            item.label = "Panes"
            item.view = panes // also in the View menu, so the first to go
        default:
            return nil
        }
        return item
    }

    private func button(_ item: NSToolbarItem, _ label: String, _ tip: String, _ symbol: String, _ action: Selector) {
        item.label = label
        item.toolTip = tip
        item.image = Self.symbol(symbol, label)
        item.isBordered = true
        item.isNavigational = true // at the left edge
        item.target = self
        item.action = action
    }

    /// `label` is what VoiceOver says, where nothing else does.
    static func symbol(_ name: String, _ label: String? = nil) -> NSImage {
        NSImage(systemSymbolName: name, accessibilityDescription: label) ?? NSImage()
    }
}
