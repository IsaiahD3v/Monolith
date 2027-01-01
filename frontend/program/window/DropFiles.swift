import AppKit

/// Files and folders dragged onto the window, from Finder or from the tree.
extension MainWindowController: NSDraggingDestination {
    func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation { draggingUpdated(sender) }

    func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation {
        let place = FileDrop.oneFile(sender) == nil ? nil : editor.dropPlace(at: sender.draggingLocation)
        editor.showDrop(place)
        return place == nil ? FileDrop.operation(sender) : .copy
    }

    func draggingExited(_ sender: (any NSDraggingInfo)?) { editor.showDrop(nil) }
    func draggingEnded(_ sender: any NSDraggingInfo) { editor.showDrop(nil) }
    func prepareForDragOperation(_ sender: any NSDraggingInfo) -> Bool { true }

    func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        editor.showDrop(nil)
        let files = FileDrop.files(sender)
        guard !files.isEmpty else { return false }
        NSApplication.shared.activate() // Finder was in front
        if let file = FileDrop.oneFile(sender), let place = editor.dropPlace(at: sender.draggingLocation) {
            window?.makeKeyAndOrderFront(nil)
            editor.open(path: file.path, at: place)
        } else {
            open(files)
        }
        return true
    }
}
