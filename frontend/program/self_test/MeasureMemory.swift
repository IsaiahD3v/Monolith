import AppKit
import MonolithKit

/// What Activity Monitor shows after every part was used, and after it was closed again.
extension SnapshotRun {
    func longDay() async {
        let folder = model.rootPath ?? sample
        func note(_ when: String) async {
            await pause(0.8)
            await memory(when, core: false)
            sayPictures()
        }
        let part = (0..<40).map { "def total_\($0)(prices, rate=0.21):\n    # Adds the tax to every price.\n    return sum(price * (1 + rate) for price in prices)\n\n" }.joined()
        func topLine() -> Int { editor.pane.map { $0.lines.line(at: $0.visibleRange.location) } ?? 0 }
        var seen = 0
        for number in 0..<12 {
            let path = folder + "/file\(number).py"
            try? String(repeating: part, count: 12).write(toFile: path, atomically: true, encoding: .utf8)
            await openFile(path)
            editor.pane?.go(toLine: 1500, column: 1)
            show()
            await pause(0.15)
            if number == 0 { seen = topLine() }
        }
        await note("12 files of 60 KB opened")
        await openFile(folder + "/file0.py")
        await pause(0.3)
        check("a file that rested is where it was", seen > 1400 && abs(topLine() - seen) <= 1, "line \(topLine()), before \(seen)")

        for name in ["one", "two", "three"] {
            let path = folder + "/\(name).py"
            try? "for n in range(6000): print(n, 'x' * 100)\n".write(toFile: path, atomically: true, encoding: .utf8)
            await run(path)
            await wait("\(name) ends") { tabs.contains { $0.hasPrefix("\(name).py, ") } }
        }
        await note("and 3 terminals full of text")

        controller.perform(.toggleLooks)
        await note("and the looks pane open")
        controller.perform(.toggleLooks)
        controller.source.openWindow()
        await note("and Source Control open")
        controller.source.closeWindow()

        if let pane = editor.pane {
            let middle = pane.convert(NSPoint(x: pane.bounds.midX, y: pane.bounds.midY), to: nil)
            pane.startPinch(at: middle)
            for _ in 0..<30 { pane.changePinch(by: 0.03); show() }
            await memory("in the middle of a pinch", core: false)
            pane.endPinch()
            controller.perform(.normalText)
        }
        await note("all of that, panes closed again")
        for path in editor.openPanes.dropFirst().map(\.document.path) where path != editor.currentPath {
            if let pane = editor.openPanes.first(where: { $0.document.path == path }) { editor.close(pane) }
        }
        for id in Array(terminal.sessions.keys) { terminal.close(id) }
        await pause(1.5) // what is free goes back to macOS after a second
        await note("and every file and terminal closed but one")
        say(await tool("/usr/bin/footprint", ["-p", String(getpid())]))
        say(await tool("/bin/sh", ["-c", "heap -s -q \(getpid()) 2>/dev/null | head -45"]))
    }

    /// Every layer that holds a picture, with the memory for it. On a Retina screen it is four times as much.
    func sayPictures() {
        var found: [(name: String, bytes: Int)] = []
        func look(_ layer: CALayer, _ isHidden: Bool) {
            let isHidden = isHidden || layer.isHidden || layer.opacity == 0
            let pixels = layer.bounds.width * layer.bounds.height * layer.contentsScale * layer.contentsScale
            if layer.contents != nil, pixels > 40_000 {
                let owner = layer.delegate.map { String(describing: type(of: $0)) } ?? String(describing: type(of: layer))
                found.append(("\(owner)\(isHidden ? " (hidden)" : "") \(Int(layer.bounds.width))x\(Int(layer.bounds.height))", Int(pixels) * 4))
            }
            layer.sublayers?.forEach { look($0, isHidden) }
        }
        for window in NSApplication.shared.windows {
            if let layer = window.contentView?.superview?.layer { look(layer, !window.isVisible) }
        }
        for pane in editor.openPanes where pane.superview == nil { if let layer = pane.layer { look(layer, true) } }
        found.sort { $0.bytes > $1.bytes }
        say("info  \(found.reduce(0) { $0 + $1.bytes } / 1_048_576) MB of pictures: " + found.prefix(14).map { "\($0.name) \($0.bytes / 1024) KB" }.joined(separator: ", "))
    }
}
