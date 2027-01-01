import AppKit
import MonolithKit

/// Folding, several cursors, whole lines, getting around and replacing.
extension SnapshotRun {
    var text: CodeTextView? { editor.pane?.textView }
    func key(_ selector: Selector) { text?.doCommand(by: selector) }
    func typeIn(_ typed: String) { text?.insertText(typed, replacementRange: NSRange(location: NSNotFound, length: 0)) }
    func onDisk(_ path: String) -> String { (try? String(contentsOfFile: path, encoding: .utf8)) ?? "" }

    func editing() async {
        guard let root = model.rootPath else { return }
        let one = root + "/one.py", two = root + "/two.py"
        let code = "def add(a, b):\n    total = a + b\n    if total:\n        print(total)\n    return total\n\n\nprint(add(1, 2))\n"
            + (1...80).map { "line_\($0) = \($0)\n" }.joined()
        try? code.write(toFile: one, atomically: true, encoding: .utf8)
        try? "print('two')\n".write(toFile: two, atomically: true, encoding: .utf8)
        await openFile(two)
        await openFile(one)
        editor.focusEditor()
        await wait("one.py has its colours") { isColoured }
        await folding()
        await cursors(code)
        await lines(code)
        await travel(one, two)
        await autosave(one)
        await crash(two)
        await openFile(one)
        await rests()
        await openFile(one)
        await replaces(one)
        controller.perform(.closeFile)
        await wait("closing a file that saves itself asks nothing", found: { editor.currentPath ?? "" }) { editor.currentPath != one && main.attachedSheet == nil }
    }

    /// How far below the top the first letter of a line is.
    private func top(_ line: Int) -> CGFloat {
        guard let pane = editor.pane, let layout = text?.layoutManager else { return -1 }
        let start = pane.lines.start(ofLine: line)
        layout.ensureLayout(forCharacterRange: NSRange(location: 0, length: start + 1))
        return layout.lineFragmentRect(forGlyphAt: layout.glyphIndexForCharacter(at: start), effectiveRange: nil).minY
    }

    private func folding() async {
        guard let pane = editor.pane, let text else { return }
        let height = top(2) - top(1)
        text.setSelectedRange(NSRange(location: 2, length: 0))
        controller.perform(.fold)
        await pause(0.3)
        check("folding hides four lines", abs(top(6) - top(1) - height) < 1, "\(top(6) - top(1)) instead of \(height)")
        check("and leaves the text alone", !editor.isEdited && pane.folding?.folds.ranges.count == 1)
        await picture("folded")
        text.setSelectedRange(NSRange(location: 14, length: 0)) // the end of the first line
        key(#selector(NSResponder.moveDown(_:)))
        check("the arrow key goes past the fold", pane.currentLine == 6 && pane.folding != nil, "line \(pane.currentLine)")
        key(#selector(NSResponder.moveUp(_:)))
        check("and back", pane.currentLine == 1 && pane.folding != nil, "line \(pane.currentLine)")
        pane.go(toLine: 3, column: 1)
        await pause(0.2)
        check("going to a folded line opens it", pane.folding == nil && abs(top(6) - top(1) - 5 * height) < 1, "\(top(6) - top(1)) for \(height)")
    }

    private func cursors(_ code: String) async {
        guard let pane = editor.pane, let text else { return }
        text.setSelectedRange(NSRange(location: 20, length: 0)) // in "total"
        controller.perform(.selectNext)
        controller.perform(.selectEvery)
        check("all places with the name are selected", pane.cursors?.count == 4, "\(pane.cursors?.count ?? 0)")
        typeIn("sum")
        check("typing changes all of them", text.string.hasPrefix("def add(a, b):\n    sum = a + b\n    if sum:\n        print(sum)\n    return sum\n"))
        await pause(0.2)
        await picture("cursors")
        key(#selector(NSResponder.deleteBackward(_:)))
        key(#selector(NSResponder.moveLeft(_:)))
        check("and so do the other keys", text.string.contains("    su = a + b\n    if su:") && pane.cursors?.count == 4)
        key(#selector(NSResponder.cancelOperation(_:)))
        check("Escape leaves one", pane.cursors == nil && pane.cursorView == nil)
        while text.undoManager?.canUndo == true { text.undoManager?.undo() }
        check("undo takes it all back", text.string == code)
    }

    func lines(_ code: String) async {
        guard let text else { return }
        text.setSelectedRange(NSRange(location: 0, length: 0))
        controller.perform(.moveLineDown)
        check("a line moves down", text.string.hasPrefix("    total = a + b\ndef add(a, b):\n"))
        controller.perform(.moveLineUp)
        check("and up again", text.string == code)
        controller.perform(.duplicateLine)
        check("a line is doubled", text.string.hasPrefix("def add(a, b):\ndef add(a, b):\n"))
        while text.undoManager?.canUndo == true { text.undoManager?.undo() }
        check("undo takes that back too", text.string == code)
    }

    private func travel(_ one: String, _ two: String) async {
        editor.pane?.go(toLine: 1, column: 1)
        editor.open(path: one, line: 60)
        controller.perform(.back)
        check("back to the line before", editor.currentLine == 1, "line \(editor.currentLine)")
        controller.perform(.forward)
        check("and forward", editor.currentLine == 60, "line \(editor.currentLine)")
        controller.perform(.nextRecent)
        editor.endCycle()
        check("Control-Tab shows the file before", editor.currentPath == two, editor.currentPath ?? "")
        controller.perform(.nextRecent)
        controller.perform(.nextRecent)
        controller.perform(.previousRecent)
        editor.endCycle()
        check("and goes on in one order", editor.currentPath == one, editor.currentPath ?? "")

        editor.model.settings.zoom = 1.5
        controller.perform(.sideBySide)
        await pause(0.3)
        let shown = all(CodePane.self, in: editor.view)
        check("two files side by side", shown.count == 2 && editor.currentPath == two && shown.allSatisfy { $0.frame.width > 150 },
              "\(shown.map(\.frame)), \(editor.currentPath ?? "")")
        check("both fill their half, without a page and at the real size",
              shown.allSatisfy { $0.textView.sheet == nil && $0.scrollView.magnification == 1 && abs($0.textView.frame.width - $0.scrollView.contentView.bounds.width) < 1.5 },
              "\(shown.map { ($0.scrollView.magnification, $0.textView.frame.width, $0.scrollView.contentView.bounds.width) })")
        check("their size can't be pinched", shown.allSatisfy { !$0.scrollView.allowsMagnification })
        await picture("side-by-side")
        if let first = shown.first(where: { $0.document.path == one }) {
            click(first.textView)
            await wait("a click makes the other one the current one", found: { editor.currentPath ?? "" }) { editor.currentPath == one }
        }
        controller.perform(.sideBySide)
        await pause(0.2)
        check("one alone has its page and its zoom back", editor.pane?.textView.sheet != nil && editor.pane?.scrollView.magnification == 1.5)
        editor.model.settings.zoom = 1
        check("and one can be pinched again", editor.pane?.scrollView.allowsMagnification == true)
        check("the selected one goes, the other stays", all(CodePane.self, in: editor.view).count == 1 && editor.currentPath == two, editor.currentPath ?? "")
        check("and the x buttons are gone", all(NSButton.self, in: editor.view).filter { $0.toolTip?.hasPrefix("Close this file") == true }.allSatisfy(\.isHidden))
        controller.perform(.sideBySide)
        await pause(0.2)
        let closing = all(NSButton.self, in: editor.slots[0]).first { $0.toolTip?.hasPrefix("Close this file") == true }
        check("each side has an x", closing?.isHidden == false && editor.slots.map(\.path) == [two, one], "\(editor.slots.map { $0.path ?? "" })")
        closing?.performClick(nil)
        check("which closes that side", editor.slots.map(\.path) == [one] && closing?.isHidden != false, "\(editor.slots.map { $0.path ?? "" })")
        await drops(one, two)
    }

    private func replaces(_ path: String) async {
        controller.perform(.replace)
        guard let panel = editor.replacePanel else { return check("the panel to replace opens", false) }
        await pause(0.3)
        await picture("replace", of: panel)
        panel.onReplace?(.init(find: "line_7", replacement: "row_7", scope: .file, matchCase: true))
        check("replacing in the file", text?.string.contains("row_7 = 7\n") == true && text?.string.contains("row_79") == true && text?.string.contains("line_7") == false)
        panel.close()
        let found = try? await model.client.send(SearchReplace(query: "print('two')", replacement: "print('three')", caseSensitive: true))
        check("replacing in the folder", found?.matches == 1, "\(String(describing: found))")
        main.makeKeyAndOrderFront(nil)
        await wait("the file is saved after it", seconds: 3) { !editor.isEdited }
    }
}
