import AppKit
import MonolithKit

/// The path in the toolbar, short and long.
extension SnapshotRun {
    func paths() async {
        guard let pathControl else { return check("the path is in the toolbar", false) }
        let label = pathControl.label, pill = pathControl.pill
        func shown() -> String { "\(label.stringValue) at \(label.font?.pointSize ?? 0) pt" }
        check("a short path has the full size", label.font?.pointSize == 13, shown())

        func isMenuOpen() -> Bool { NSApplication.shared.windows.contains { $0.isVisible && String(describing: type(of: $0)).contains("Popover") } }
        check("without the pointer it is a small pill", pathControl.frame.width < 70 && pill.stringValue == "path" && pill.alphaValue == 1 && label.alphaValue == 0,
              "\(pathControl.frame.width) wide, \(pill.alphaValue), \(label.alphaValue)")
        await picture("path-pill")
        if let enter = pointer(.mouseEntered, over: pathControl) { pathControl.mouseEntered(with: enter) }
        await wait("hovering over the path opens its menu", seconds: 3) { isMenuOpen() }
        await wait("and the pill grows to the path", found: { "\(pathControl.frame.width) wide, \(label.alphaValue)" }) {
            pathControl.frame.width > label.frame.width && label.alphaValue == 1 && pill.alphaValue == 0
        }
        await picture("path-menu")
        if let exit = pointer(.mouseExited, over: pathControl) { pathControl.mouseExited(with: exit) }
        await wait("the menu closes when the pointer leaves", seconds: 3) { !isMenuOpen() }
        await wait("and the path is a pill again", found: { "\(pathControl.frame.width) wide" }) { pathControl.frame.width < 70 && pill.alphaValue == 1 }

        // The screen, and so the room for a path, isn't the same on every Mac.
        guard let long = makeFile(pathLength: Int(pathControl.room * 0.18)), let longer = makeFile(pathLength: 240) else { return check("long paths can be made", false) }
        if let enter = pointer(.mouseEntered, over: pathControl) { pathControl.mouseEntered(with: enter) } // to see them whole
        await openFile(long)
        let size = label.font?.pointSize ?? 0
        check("a long path has a smaller font", size < 13 && !label.stringValue.hasSuffix("…"), shown())
        await picture("long-path")
        await openFile(longer)
        check("a longer one is cut at the smallest size", label.font?.pointSize == 9 && label.stringValue.hasSuffix("…"), shown())
        await picture("longest-path")
        if let exit = pointer(.mouseExited, over: pathControl) { pathControl.mouseExited(with: exit) }
        let outline = tree.outline, last = outline.selectedRow
        let cell = last < 0 ? nil : outline.view(atColumn: 0, row: last, makeIfNecessary: true) as? TreeCellView
        cell?.layoutSubtreeIfNeeded()
        check("a file deep in folders still shows its name", (cell?.label.frame.width ?? 0) > 60 && (cell?.icon.frame.width ?? 0) > 10,
              "level \(outline.level(forRow: last)): \(Int(cell?.label.frame.width ?? 0)) points")
        await openFile("app/orders.py")
        await wait("another file right after the pointer left doesn't keep the path open", found: { "\(pathControl.frame.width) wide" }) { pathControl.frame.width < 70 }
    }

    /// A file whose path is nearly this long as the toolbar shows it.
    private func makeFile(pathLength: Int) -> String? {
        let names = ["services", "payments", "providers", "settlement", "europe"]
        var folder = root, count = 0
        while Paths.short(folder).count + 1 + names[count % 5].count + "/reconcile.py".count <= pathLength {
            folder += "/" + names[count % 5]
            count += 1
        }
        let path = folder + "/reconcile.py"
        do {
            try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
            try "total = 0\n".write(toFile: path, atomically: true, encoding: .utf8)
        } catch { return nil }
        return path
    }
}
