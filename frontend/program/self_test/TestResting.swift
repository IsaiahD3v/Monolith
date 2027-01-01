import AppKit
import MonolithKit

/// What updates while nobody uses Monolith, and that the rest catches up.
extension SnapshotRun {
    func rests() async {
        let code = root + "/resting.py", notes = root + "/notes.txt"
        func write(_ text: String, _ path: String) { try? text.write(toFile: path, atomically: false, encoding: .utf8) }
        func shown(_ path: String) -> String { editor.openPanes.first { $0.document.path == path }?.textView.string ?? "nothing" }
        func rows() -> Int { all(NSOutlineView.self, in: tree.view).first?.numberOfRows ?? 0 }
        write("old\n", code)
        write("old\n", notes)
        await openFile(code)
        await openFile(notes)
        await pause(1)
        let before = rows()
        defer { Attention.shared.fixed = .using }

        Attention.shared.fixed = .looking
        write("new\n", code)
        write("new\n", notes)
        write("", root + "/another.txt")
        await wait("a text file follows the disk while the user only looks", found: { shown(notes) }) { shown(notes) == "new\n" }
        await pause(0.7)
        check("code and the tree wait", shown(code) == "old\n" && rows() == before, "\(shown(code)), \(before) and \(rows()) rows")

        Attention.shared.fixed = .away
        write("newer\n", notes)
        await pause(1)
        check("out of sight nothing updates", shown(notes) == "new\n" && shown(code) == "old\n" && rows() == before)

        Attention.shared.fixed = .looking
        let seen = await milliseconds({ Attention.shared.seenOrNot() }, until: { shown(notes) == "newer\n" })
        check("on screen again, the text is there, and the code still waits", shown(notes) == "newer\n" && shown(code) == "old\n")
        Attention.shared.fixed = .using
        let file = await milliseconds({ Attention.shared.touched() }, until: { shown(code) == "new\n" })
        let list = await milliseconds({}, until: { rows() == before + 1 })
        say("info  on screen again, a text file is up to date after \(seen) ms; touched, the code after \(file) ms and the tree after \(file + list) ms")
        await wait("a touch brings all of it up to date", found: { "\(shown(code)), \(shown(notes)), \(rows()) rows" }) {
            shown(code) == "new\n" && shown(notes) == "newer\n" && rows() == before + 1
        }
        for pane in editor.openPanes where [code, notes].contains(pane.document.path) { editor.close(pane) }
        for path in [code, notes, root + "/another.txt"] { try? FileManager.default.removeItem(atPath: path) }
        await wait("the tree lets go of them") { rows() == before - 2 }
        await minimizes()
    }

    /// The real thing: in the Dock nobody sees Monolith, and back on screen somebody does.
    private func minimizes() async {
        Attention.shared.fixed = nil
        let start = ProcessInfo.processInfo.systemUptime
        for _ in 0..<1000 { _ = Attention.shared.level }
        say("info  knowing whether the user is there takes \(Int((ProcessInfo.processInfo.systemUptime - start) * 1000)) µs")
        check("open on screen, Monolith is seen", Attention.shared.level != .away)
        main.miniaturize(nil)
        await wait("in the Dock it is away") { Attention.shared.level == .away }
        main.deminiaturize(nil)
        await wait("and back on screen it isn't") { Attention.shared.level != .away }
        main.makeKeyAndOrderFront(nil)
        await wait("its window has the keys again") { main.isKeyWindow }
    }

    /// Source control asks Git nothing until the user touches Monolith.
    func sourceRests() async {
        let store = controller.source.store, path = root + "/resting.txt"
        Attention.shared.fixed = .looking
        try? "here\n".write(toFile: path, atomically: true, encoding: .utf8)
        await pause(1)
        check("source control waits while the user only looks", store.files.isEmpty)
        Attention.shared.fixed = .using
        let took = await milliseconds({ Attention.shared.touched() }, until: { !store.files.isEmpty })
        say("info  touched, source control is up to date after \(took) ms")
        try? FileManager.default.removeItem(atPath: path)
        await wait("and follows again") { store.files.isEmpty }
    }

    /// How long something takes to show. It looks every half millisecond, for two seconds at most.
    func milliseconds(_ start: () -> Void, until isDone: () -> Bool) async -> Int {
        let began = ProcessInfo.processInfo.systemUptime
        start()
        while !isDone(), ProcessInfo.processInfo.systemUptime - began < 2 { await pause(0.0005) }
        return Int(((ProcessInfo.processInfo.systemUptime - began) * 1000).rounded())
    }

    /// A program in a terminal goes on while nobody sees it, and all it wrote is there afterwards.
    func runsUnseen() async {
        guard let id = terminal.sessions.values.first(where: { $0.isRunning })?.termID else { return check("a shell is open", false) }
        let done = root + "/unseen.done"
        Attention.shared.fixed = .away
        defer { Attention.shared.fixed = .using }
        model.client.post(TermInput(termID: id, data: Data("seq 1 200000; touch '\(done)'\n".utf8))) // 1.3 MB, far more than the core holds back
        await wait("a program goes on out of sight", seconds: 20) { FileManager.default.fileExists(atPath: done) }
        try? FileManager.default.removeItem(atPath: done)
        // Out of sight, output waits a moment. Once the terminal is seen, it comes at once.
        let hub = TerminalHub.shared(for: model)
        await pause(0.5)
        model.client.post(TermInput(termID: id, data: Data("echo seen-$((40 + 2))\n".utf8)))
        await wait("output waits while nobody sees it", seconds: 2) { !hub.waiting.isEmpty }
        Attention.shared.fixed = .looking
        let took = await milliseconds({ Attention.shared.seenOrNot() }, until: { hub.waiting.isEmpty })
        say("info  on screen again, a terminal is up to date after \(took) ms")
    }
}
