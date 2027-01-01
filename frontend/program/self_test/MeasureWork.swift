import AppKit
import MonolithKit

/// How much processor time the app needs for what a user does all day, and what it spends it on.
extension SnapshotRun {
    func work() async {
        await openFile((model.rootPath ?? sample) + "/file3.py")
        await pause(1)
        guard let pane = editor.pane else { return check("there is code to work in", false) }
        main.makeFirstResponder(pane.textView)

        /// Each step 60 times a second for three seconds, while `sample` looks on.
        func look(_ what: String, _ step: (Int) -> Void) async {
            await pause(0.5)
            var start = cpu()
            for turn in 0..<120 { step(turn); await pause(0.014) }
            row("Processor time for \(what), 120 steps", String(format: "%.0f ms, %.2f ms each", (cpu() - start) * 1000, (cpu() - start) * 1000 / 120))
            let file = folder + "/work-\(what.split(separator: " ").joined(separator: "-")).txt"
            async let profile = tool("/usr/bin/sample", [String(getpid()), "2", "1", "-mayDie", "-file", file])
            await pause(0.4)
            start = now
            var turn = 120
            while now - start < 2 { step(turn); turn += 1; await pause(0.014) }
            _ = await profile
        }
        func move(over view: NSView, _ turn: Int) {
            let area = view.visibleRect, part = CGFloat(turn % 40) / 40
            let point = view.convert(NSPoint(x: area.minX + area.width * part, y: area.minY + area.height * part), to: nil)
            guard let event = NSEvent.mouseEvent(with: .mouseMoved, location: point, modifierFlags: [], timestamp: now, windowNumber: main.windowNumber,
                                                 context: nil, eventNumber: 0, clickCount: 0, pressure: 0) else { return }
            NSApplication.shared.postEvent(event, atStart: false)
        }

        await look("doing nothing") { _ in }
        await look("the pointer over the code") { move(over: pane.textView, $0) }
        await look("the pointer over the tree") { move(over: tree.outline, $0) }
        let clip = pane.scrollView.contentView
        await look("scrolling") { turn in
            clip.scroll(to: NSPoint(x: clip.bounds.minX, y: CGFloat(turn % 400) * 23))
            pane.scrollView.reflectScrolledClipView(clip)
        }
        await look("typing") { turn in
            guard let key = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: now, windowNumber: main.windowNumber, context: nil,
                                             characters: turn % 30 == 0 ? "\r" : "x", charactersIgnoringModifiers: turn % 30 == 0 ? "\r" : "x", isARepeat: false,
                                             keyCode: turn % 30 == 0 ? 36 : 7) else { return }
            main.sendEvent(key)
        }
        await look("the cursor keys") { turn in pane.textView.doCommand(by: turn % 60 < 30 ? #selector(NSResponder.moveUp(_:)) : #selector(NSResponder.moveDown(_:))) }
        let size = main.contentLayoutRect.size
        await look("resizing the window") { turn in main.setContentSize(NSSize(width: size.width - CGFloat(turn % 50) * 2, height: size.height)) }
        main.setContentSize(size)
        pane.undo.undo()
        try? await editor.saveAll() // autosave is off here
    }
}
