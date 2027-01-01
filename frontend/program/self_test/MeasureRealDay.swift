import AppKit
import MonolithKit

/// Memory on a real Mac: a window as large as a laptop's screen, drawn as on a Retina screen, and what people do in
/// the first minutes. For each step: what it leaves behind, and the highest it was on the way.
extension SnapshotRun {
    func realDay() async {
        let before = main.frame
        ActLikeRetina.start()
        Theme.ignoresSystem = true // GitHub's Mac has reduced motion on, and then nothing slides
        defer { Theme.ignoresSystem = false }
        let peak = PeakWatch(getpid())
        func note(_ when: String) async {
            await pause(1.3)
            let high = peak.take()
            row("Real size: \(when)", String(format: "%.0f MB footprint, %.0f MB at most on the way", footprint(getpid()), high), "100 MB footprint")
            let parts = await tool("/usr/bin/footprint", ["-p", String(getpid())]).split(separator: "\n")
                .filter { $0.contains(" MB ") && !$0.contains("Monolith") }.prefix(7).map { $0.split(separator: " ").joined(separator: " ") }
            say("info  " + parts.joined(separator: " | "))
            sayPictures()
            _ = peak.take()
        }
        func several(_ times: Int, _ command: Command) async {
            for _ in 0..<times {
                controller.perform(command)
                await pause(0.5)
            }
        }
        func pinch() async {
            guard let pane = editor.pane else { return }
            pane.startPinch(at: pane.convert(NSPoint(x: pane.bounds.midX, y: pane.bounds.midY), to: nil))
            for step in 0..<40 {
                pane.changePinch(by: step < 20 ? 0.04 : -0.04)
                show()
                await pause(0.016)
            }
            pane.endPinch()
            controller.perform(.normalText)
        }
        await note("the window, small")
        ActLikeRetina.allowAnySize()
        main.setFrame(NSRect(x: 0, y: 0, width: 1728, height: 1080), display: true)
        say("info  the window is \(main.frame.size)")
        await note("the window, as large as a laptop's screen")
        controller.welcome()
        await pause(0.8)
        controller.welcomeWindow?.window.performClose(nil)
        await note("the first window came and went")
        try? await model.openFolder(sample)
        await openFile(sample + "/app/orders.py")
        await note("a folder and a file")
        model.settings.looks.hasPage = true
        await note("on a page")
        await several(6, .toggleTree)
        await note("the tree slid 6 times")
        await several(6, .toggleAgent)
        await note("the agent slid 6 times")
        await pinch()
        await note("a pinch")
        await pinch()
        await pinch()
        await note("2 more pinches")
        await several(2, .toggleLooks)
        await note("the looks came and went")
        await several(2, .toggleTerminal)
        await note("the terminal came and went")
        await several(6, .toggleTerminal)
        await note("and 3 times more")
        controller.perform(.toggleTerminal)
        await note("the terminal stays open")
        for view in [editor.pane?.textView, terminal.host.session?.view] as [NSView?] {
            let formats = (view?.layer?.sublayers ?? []).filter { $0.contents != nil && !($0.delegate is NSView) }.map(\.contentsFormat)
            check("the letters take 8 bits a colour, not 16", !formats.isEmpty && formats.allSatisfy { $0 == .RGBA8Uint }, "\(formats.map(\.rawValue))")
        }
        controller.perform(.toggleTerminal)
        for file in ["README.md", "app/orders.py", "README.md", "app/orders.py"] { await openFile(sample + "/" + file) }
        await note("between two files")
        for step in 0..<40 {
            main.setFrame(NSRect(x: 0, y: 0, width: 1728 - CGFloat(step) * 10, height: 1080 - CGFloat(step) * 5), display: true)
            await pause(0.016)
        }
        await note("the window resized")
        await pause(10)
        await note("10 s later")
        say(await tool("/usr/bin/footprint", ["-p", String(getpid())]))
        say(await tool("/bin/sh", ["-c", "heap -s -q \(getpid()) 2>/dev/null | head -60"]))
        main.setFrame(before, display: true)
    }
}

/// Looks every other millisecond how much memory a process has, because the highest moments are short.
final class PeakWatch: @unchecked Sendable {
    private let lock = NSLock()
    private var high = 0.0

    init(_ pid: Int32) {
        Thread.detachNewThread { [weak self] in
            while let self {
                let now = footprint(pid)
                self.lock.withLock { self.high = max(self.high, now) }
                usleep(2000)
            }
        }
    }

    /// The highest since the last time this was asked.
    func take() -> Double { lock.withLock { defer { high = 0 }; return high } }
}
