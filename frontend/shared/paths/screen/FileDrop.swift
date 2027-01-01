import AppKit

/// Files and folders dragged onto the window open, as with File > Open. One file over the code can stand beside the
/// one that is open. The tree and the code are drop targets of their own: the tree takes only its own rows, the code
/// passes files on to the window.
@MainActor
enum FileDrop {
    private static var last: (drag: Int, file: URL?)?

    static func hasFiles(_ drag: any NSDraggingInfo) -> Bool {
        drag.draggingPasteboard.canReadObject(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true])
    }

    static func files(_ drag: any NSDraggingInfo) -> [URL] {
        drag.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
    }

    /// The file, if it is one and not a folder. Looked up once for each drag, and not for every move of it.
    static func oneFile(_ drag: any NSDraggingInfo) -> URL? {
        if let last, last.drag == drag.draggingSequenceNumber { return last.file }
        let files = files(drag)
        var isFolder: ObjCBool = false
        let isOne = files.count == 1 && FileManager.default.fileExists(atPath: files[0].path, isDirectory: &isFolder) && !isFolder.boolValue
        last = (drag.draggingSequenceNumber, isOne ? files[0] : nil)
        return isOne ? files[0] : nil
    }

    /// Away from the code: nothing for a row of Monolith's own tree, which can only be moved inside the tree.
    static func operation(_ drag: any NSDraggingInfo) -> NSDragOperation { drag.draggingSource == nil ? .copy : [] }
}
