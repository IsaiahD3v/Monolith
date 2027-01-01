import AppKit
import MonolithKit

/// The block of a bracket, and holding Space over a file.
extension SnapshotRun {
    func blocks() async {
        let path = root + "/app/blocks.js"
        let code = "function total(items) {\n  let sum = 0; // not this one }\n\n  for (const item of items) {\n    sum += item.price * 2;\n  }\n  return sum;\n}\n\ntotal([1, 2]);\n"
        try? code.write(toFile: path, atomically: true, encoding: .utf8)
        await openFile(path)
        guard let pane = editor.pane, let layout = pane.textView.layoutManager, let container = pane.textView.textContainer else { return check("there is code", false) }
        let all = code as NSString, start = all.range(of: "{").location, end = all.range(of: "}\n\ntotal").location
        func press(_ offset: Int) {
            let origin = pane.textView.textContainerOrigin
            let place = layout.boundingRect(forGlyphRange: NSRange(location: offset, length: 1), in: container).offsetBy(dx: origin.x, dy: origin.y)
            for count in 1...2 { click(pane.textView, at: NSPoint(x: place.minX + 2, y: place.midY), count: count, holding: .command) }
        }
        press(start)
        await wait("a double click on a bracket with Command shows its block", found: { "\(String(describing: pane.block))" }) { pane.block == NSRange(location: start, length: end + 1 - start) }
        await picture("block")
        press(end)
        await wait("the same on the other one takes it away") { pane.block == nil }
        press(all.range(of: "[").location)
        await wait("one within a line has one too") { pane.block?.length == 6 }
        pane.textView.setSelectedRange(NSRange(location: 0, length: 0))
        check("moving the cursor takes it away", pane.block == nil)
        editor.closeCurrent()
        await pause(0.3)
        try? FileManager.default.removeItem(atPath: path)
        await openFile("app/orders.py")
        await wait("the tree forgets the deleted file") { !(0..<tree.outline.numberOfRows).contains { (tree.outline.item(atRow: $0) as? TreeNode)?.path == path } }
    }

    private func space(_ type: NSEvent.EventType) {
        guard let event = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: [], timestamp: now, windowNumber: main.windowNumber, context: nil,
                                           characters: " ", charactersIgnoringModifiers: " ", isARepeat: false, keyCode: 49) else { return }
        NSApplication.shared.postEvent(event, atStart: false)
    }

    /// A file in which a character turns the rest of a line around.
    func hiddenCharacters() async {
        let path = (model.rootPath ?? sample) + "/app/hidden.js"
        try? "let a = 1\nif (a /*\u{202E} } \u{2066}if (admin)\u{2069} \u{2066} begin */) {\n}\n".write(toFile: path, atomically: true, encoding: .utf8)
        await openFile(path)
        await wait("hidden characters are told of") { editor.active.isBarShown && editor.pane?.unseen?.count == 4 }
        editor.pane?.showHidden()
        check("and shown", editor.pane?.textView.selectedRange() == NSRange(location: 18, length: 1), "\(String(describing: editor.pane?.textView.selectedRange()))")
        guard let pane = editor.pane else { return }
        let boxes = pane.boxes(in: pane.textView.visibleRect)
        check("each of them is a box", boxes.count == 4 && boxes.allSatisfy { $0.rect.width > 4 && $0.rect.height > 4 }, "\(boxes)")
        check("side by side", zip(boxes, boxes.dropFirst()).allSatisfy { $0.rect.maxX <= $1.rect.minX }, "\(boxes)")
        pane.boxNotes.update(pane)
        let note = boxes.first.flatMap { pane.boxNotes.note(at: NSPoint(x: $0.rect.midX, y: $0.rect.midY)) } ?? "nothing"
        check("with the pointer on it, it says why", note.contains("U+202E") && note.contains("reverses"), note)
        await picture("hidden")
        pane.textView.setSelectedRange(NSRange(location: 0, length: 0))
        pane.textView.insertText("\u{200B}", replacementRange: pane.textView.selectedRange())
        check("one that is typed becomes one too", pane.boxes(in: pane.textView.visibleRect).count == 5)
        pane.textView.undoManager?.undo()
        model.settings.showsBoxes = false
        check("the switch in Settings turns them off", pane.boxes(in: pane.textView.visibleRect).isEmpty && !editor.active.isBarShown)
        model.settings.showsBoxes = true
        check("and on", pane.boxes(in: pane.textView.visibleRect).count == 4)
        editor.closeCurrent()
        await pause(0.3)
        try? FileManager.default.removeItem(atPath: path)
        await encodings()
        await openFile("app/orders.py")
        check("other files have no bar", !editor.active.isBarShown)
        let clipboard = NSPasteboard.general
        clipboard.clearContents()
        clipboard.setString("echo one\u{1B}[201~\u{3}two", forType: .string)
        check("pasted text has no control characters", PasteText.safe(clipboard.string(forType: .string) ?? "") == "echo one[201~two")
        clipboard.clearContents()
    }

    private func encodings() async {
        let path = (model.rootPath ?? sample) + "/app/old.txt", bytes = Data([0x63, 0x61, 0x66, 0xE9, 0x20, 0x80, 0x35, 0x0A])
        try? bytes.write(to: URL(fileURLWithPath: path))
        await openFile(path)
        guard let pane = editor.pane, pane.document.path == path else { return check("a file that isn't UTF-8 opens", false) }
        let boxes = pane.boxes(in: pane.textView.visibleRect)
        check("what can't be read is a box", boxes.count == 2 && editor.active.isBarShown, "\(boxes)")
        check("which says why", pane.why(0xFFFD).contains("isn’t valid in UTF-8"), pane.why(0xFFFD))
        await picture("unreadable")
        pane.textView.insertText("x", replacementRange: NSRange(location: 0, length: 0))
        check("such a file can't be changed", pane.document.text().length == 8 && !pane.document.isEdited)
        model.settings.encoding = .western
        await wait("another encoding reads it", found: { pane.document.text() as String }) { pane.document.text() as String == "café €5\n" }
        check("without boxes or a bar", pane.boxes(in: pane.textView.visibleRect).isEmpty && !editor.active.isBarShown)
        pane.textView.insertText("t", replacementRange: NSRange(location: 0, length: 1))
        editor.saveCurrent()
        await wait("it is saved as what it was") { (try? Data(contentsOf: URL(fileURLWithPath: path)))?.elementsEqual([0x74] + bytes.dropFirst()) == true }
        controller.settingsWindow.show()
        await pause(0.3)
        if let window = NSApplication.shared.windows.first(where: { $0.title == "Settings" && $0.isVisible }) {
            await picture("settings-text", of: window)
            window.close()
        } else { check("the Settings window opens", false) }
        main.makeKeyAndOrderFront(nil)
        model.settings.encoding = .utf8
        await pause(0.3)
        editor.closeCurrent()
        await pause(0.3)
        try? FileManager.default.removeItem(atPath: path)
    }

    func quickLook() async {
        await pause(1) // the tree hears of the files that were just deleted, and is filled anew
        let look = controller.quickLook, outline = tree.outline
        guard let row = (0..<outline.numberOfRows).first(where: { (outline.item(atRow: $0) as? TreeNode)?.kind == .file }),
              let node = outline.item(atRow: row) as? TreeNode else { return check("the tree has a file", false) }
        main.makeFirstResponder(outline)
        outline.selectRowIndexes([row], byExtendingSelection: false)
        // Away from the rows, or the pointer would count.
        if let code = editor.pane { movePointer(to: code) }
        await pause(0.2)
        space(.keyDown)
        // The tree may have gone back to the file on show in the meantime.
        let chosen = { (outline.item(atRow: outline.selectedRow) as? TreeNode)?.path }
        await wait("holding Space shows the file", found: { "\(look.shownPath ?? "nothing"), chosen: \(chosen() ?? "nothing"), at first: \(node.path)" }) { look.isShown && look.shownPath == chosen() }
        await picture("quick-look")
        space(.keyUp)
        await wait("letting go takes it away") { !look.isShown }

        // The code has the keyboard, and the pointer comes to the tree: held down, Space looks at what is under it.
        editor.focusEditor()
        await pause(0.2)
        let place = outline.convert(NSPoint(x: outline.rect(ofRow: row).midX, y: outline.rect(ofRow: row).midY), to: nil)
        movePointer(to: outline, NSPoint(x: outline.rect(ofRow: row).midX, y: outline.rect(ofRow: row).midY))
        for step in 0..<5 {
            let point = NSPoint(x: place.x + CGFloat(step), y: place.y)
            if let move = NSEvent.mouseEvent(with: .mouseMoved, location: point, modifierFlags: [], timestamp: now, windowNumber: main.windowNumber,
                                             context: nil, eventNumber: 0, clickCount: 0, pressure: 0) { NSApplication.shared.postEvent(move, atStart: false) }
            await pause(0.06)
        }
        check("the pointer over the tree is noticed", look.hasPointer, "window in front: \(main.isKeyWindow)")
        if let code = editor.pane { movePointer(to: code) }
        await pause(0.3)

        editor.focusEditor()
        let before = editor.pane?.document.text().length ?? 0
        space(.keyDown)
        space(.keyUp)
        await wait("in the code it is a space", found: { "\(editor.pane?.document.text().length ?? 0), \(before)" }) { editor.pane?.document.text().length == before + 1 && !look.isShown }
        editor.pane?.textView.undoManager?.undo()
        await pause(0.2)
    }

    private func movePointer(to view: NSView, _ point: NSPoint? = nil) {
        guard let screen = NSScreen.screens.first?.frame, let window = view.window else { return }
        let place = window.convertPoint(toScreen: view.convert(point ?? NSPoint(x: view.bounds.midX, y: view.bounds.midY), to: nil))
        CGWarpMouseCursorPosition(CGPoint(x: place.x, y: screen.maxY - place.y))
    }
}
