import AppKit
import MonolithKit

/// How long a terminal takes to show what a program answers to a key, what it prints by itself, and a lot of text.
extension SnapshotRun {
    /// Answers each key in two pieces, as shells and agents do, then prints lines by itself, then 20 MB at once.
    private static let program = #"""
    import os, sys, time, tty
    tty.setraw(0)
    def say(text): os.write(1, text.encode())
    say("ready")
    for turn in range(60):
        os.read(0, 1)
        say("\r\x1b[2Kkey %d" % turn)
        time.sleep(0.002)
        say(" done")
    os.read(0, 1)
    for turn in range(120):
        say("\r\x1b[2Kline %d." % turn)
        time.sleep(0.007 if turn % 3 else 0.05)
    time.sleep(0.5)
    say("\r\x1b[2Klots")
    os.read(0, 1)
    line = "\x1b[32m%s\x1b[0m def total(prices): return sum(prices)\r\n" % ("x" * 30)
    lot = (line * 800).encode()
    for turn in range(20 * 1024 * 1024 // len(lot)):
        left = lot
        while left: left = left[os.write(1, left):]
    say("end")
    time.sleep(1)
    """#

    func terminalSpeed() async {
        let path = (model.rootPath ?? sample) + "/app/speed.py"
        try? Self.program.write(toFile: path, atomically: true, encoding: .utf8)
        await run(path)
        await wait("the program to measure with runs") { terminal.isRunActive }
        guard let session = terminal.host.session else { return check("there is a terminal to measure", false) }

        // The view says when it takes in what changed. It is on screen when the main thread has nothing left to do
        // after that: macOS draws and hands over right before. Nothing is drawn earlier than in normal use.
        var updated: (text: String, time: Double)?
        var onScreen: ((_ text: String, _ updated: Double) -> Void)?
        session.onDraw = { [weak session] in
            let text = session?.cursorLine ?? ""
            if updated?.text != text { updated = (text, ProcessInfo.processInfo.systemUptime) }
        }
        let watcher = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.beforeWaiting.rawValue, true, .max) { [weak session] _, _ in
            MainActor.assumeIsolated {
                guard let drawn = updated, session?.view.needsDisplay == false else { return }
                updated = nil
                onScreen?(drawn.text, drawn.time)
            }
        }
        CFRunLoopAddObserver(CFRunLoopGetMain(), watcher, .commonModes)
        defer {
            CFRunLoopRemoveObserver(CFRunLoopGetMain(), watcher, .commonModes)
            session.onDraw = nil
        }

        await wait("it is ready", found: { session.cursorLine }) { session.cursorLine == "ready" }
        await pause(0.5)

        var times: [Double] = []
        for turn in 0..<60 {
            var end: Double?
            onScreen = { [weak self] text, _ in if text == "key \(turn) done", end == nil { end = self?.now } }
            let start = now
            press("x")
            while end == nil, now < start + 2 { await pause(0.001) }
            if let end { times.append(end - start) }
            await pause(0.05)
        }
        check("60 keys get 60 answers in the terminal", times.count == 60, "\(times.count)")
        spread("Terminal: key to the whole answer on screen, with the program's own 2 ms or more", times)

        // When each line came in from the core, and when it or a later one was on screen.
        let arrivals = Arrivals()
        model.client.onEvent(TermData.self) { arrivals.note($0.data) }
        var updates: [Double] = []
        times = []
        onScreen = { [weak self] text, updated in
            let words = text.split(separator: " ")
            guard let self, words.first == "line", let line = words.last.flatMap({ Int($0.dropLast()) }) else { return }
            let now = self.now
            for arrival in arrivals.take(upTo: line) {
                times.append(now - arrival)
                updates.append(max(0, updated - arrival))
            }
        }
        press("x")
        await wait("it prints by itself", seconds: 15, found: { session.cursorLine }) { session.cursorLine == "lots" }
        check("the lines are drawn", times.count > 100, "\(times.count)")
        spread("Terminal: output without a key, from the core to on screen", times)
        spread("Terminal: of that, until the view takes it in", updates)
        onScreen = nil

        for (what, area) in [("one line", NSRect(x: 0, y: 0, width: session.view.bounds.width, height: 16)), ("all of it", session.view.bounds)] {
            times = []
            for _ in 0..<40 {
                session.view.setNeedsDisplay(area)
                let start = now
                main.displayIfNeeded()
                let drawn = now
                CATransaction.flush()
                times += [drawn - start]
                updates.append(now - drawn)
                await pause(0.02)
            }
            spread("Terminal: drawing \(what)", times)
            spread("Terminal: handing that to macOS", Array(updates.suffix(40)))
        }

        let start = now
        press("x")
        while session.cursorLine != "end", now < start + 30 { await pause(0.001) }
        row("Terminal: 20 MB of text", ms(now - start))
        check("20 MB of text come through", session.cursorLine == "end", session.cursorLine)
        await wait("the program ends") { !terminal.isRunActive }
    }

    private func press(_ letter: String) {
        guard let key = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: now, windowNumber: main.windowNumber, context: nil,
            characters: letter, charactersIgnoringModifiers: letter, isARepeat: false, keyCode: 7) else { return }
        main.sendEvent(key)
    }

    private func spread(_ what: String, _ times: [Double]) {
        guard !times.isEmpty else { return }
        let sorted = times.sorted()
        row(what + ": middle, 95th, slowest", [0.5, 0.95, 1].map { ms(sorted[Int(Double(sorted.count - 1) * $0)]) }.joined(separator: ", "))
    }
}

/// When the lines of the program came in. Noted on the client's own thread, before the app's main thread has a turn.
private final class Arrivals: @unchecked Sendable {
    private let lock = NSLock()
    private var waiting: [(line: Int, time: Double)] = []

    func note(_ data: Data) {
        let time = ProcessInfo.processInfo.systemUptime
        let lines = String(decoding: data, as: UTF8.self).components(separatedBy: "line ").dropFirst()
        lock.lock()
        defer { lock.unlock() }
        waiting += lines.compactMap { text in Int(text.prefix { $0.isNumber }).map { ($0, time) } }
    }

    func take(upTo line: Int) -> [Double] {
        lock.lock()
        defer { lock.unlock() }
        let done = waiting.filter { $0.line <= line }.map(\.time)
        waiting.removeAll { $0.line <= line }
        return done
    }
}
