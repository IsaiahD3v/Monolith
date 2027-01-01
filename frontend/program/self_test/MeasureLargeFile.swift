import AppKit
import MonolithKit

/// How long a 5 MB file takes to open, and each key in it.
extension SnapshotRun {
    func largeFile() async {
        let part = "def total(prices, rate=0.21):\n    # Adds the tax to every price.\n    return sum(price * (1 + rate) for price in prices)\n\n"
        let count = 5 * 1024 * 1024 / part.utf8.count
        let path = (model.rootPath ?? sample) + "/large.py"
        try? String(repeating: part, count: count).write(toFile: path, atomically: true, encoding: .utf8)

        var start = now
        editor.open(path: path)
        while editor.currentPath != path, now < start + 20 { await pause(0.001) }
        show()
        row("Opening a 5 MB file, until its text is drawn", ms(now - start))
        guard let pane = editor.pane, editor.currentPath == path else { return check("a 5 MB file opens", false) }

        start = now
        pane.go(toLine: count * 2, column: 1) // each part has four lines
        show()
        row("Going to its middle", ms(now - start))
        await pause(2)
        await typing(in: pane.textView)

        start = now
        controller.perform(.save)
        while editor.isEdited, now < start + 20 { await pause(0.001) }
        row("Saving it", ms(now - start))
        check("the 5 MB file is saved", !editor.isEdited)
    }

    /// The app's part of the time from key to screen: from the key event until the drawn window is handed to the
    /// window server. The keyboard, and the wait for the next refresh of the screen, come on top.
    func typing(in text: NSTextView) async {
        main.makeFirstResponder(text)
        let length = text.string.utf16.count
        var times: [Double] = []
        for _ in 0..<100 {
            guard let key = NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: [], timestamp: now, windowNumber: main.windowNumber, context: nil,
                characters: "x", charactersIgnoringModifiers: "x", isARepeat: false, keyCode: 7) else { continue }
            let start = now
            main.sendEvent(key)
            show()
            times.append(now - start)
            await pause(0.05)
        }
        guard text.string.utf16.count == length + 100, times.count == 100 else {
            return check("100 keys give 100 letters", false, "\(text.string.utf16.count - length)")
        }
        times.sort()
        row("Key to drawn window in it, 100 keys: middle, 95th, slowest", [50, 94, 99].map { ms(times[$0]) }.joined(separator: ", "), "16 ms")
    }
}
