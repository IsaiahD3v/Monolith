import AppKit
import MonolithKit

/// Memory after the things that a real day repeats: scrolling through whole files, and source control with a lot in it.
/// Each step says what macOS counts, so that what grows has a name.
extension SnapshotRun {
    func heavyUse() async {
        model.settings.autosave = 0
        let folder = sample + "/heavy"
        ActLikeRetina.start()
        func note(_ when: String) async {
            await pause(0.8)
            await memory(when, core: false)
            let parts = await tool("/usr/bin/footprint", ["-p", String(getpid())]).split(separator: "\n")
                .filter { $0.contains(" MB ") && !$0.contains("Monolith") }.prefix(7).map { $0.split(separator: " ").joined(separator: " ") }
            say("info  " + parts.joined(separator: " | "))
        }
        func git(_ arguments: [String]) async { _ = await tool("/usr/bin/git", ["-C", folder] + arguments) }
        func scroll(_ view: NSScrollView?) async {
            guard let view, let document = view.documentView else { return }
            let height = document.frame.height
            for step in 0...60 {
                view.contentView.scroll(to: NSPoint(x: 0, y: (height - view.contentView.bounds.height) * CGFloat(step) / 60))
                view.reflectScrolledClipView(view.contentView)
                show()
                await pause(0.01)
            }
        }

        let part = (0..<40).map { "def total_\($0)(prices, rate=0.21):\n    # Adds the tax to every price.\n    return sum(price * (1 + rate) for price in prices)\n\n" }.joined()
        try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        for number in 0..<24 { try? String(repeating: part, count: 12).write(toFile: folder + "/big\(number).py", atomically: true, encoding: .utf8) }
        await git(["init", "-q"])
        await git(["add", "-A"])
        await git(["-c", "user.name=a", "-c", "user.email=a@b.c", "commit", "-qm", "All"])
        _ = await tool("/bin/sh", ["-c", "cd '\(folder)' && for n in $(seq 150); do git -c user.name=a -c user.email=a@b.c commit -q --allow-empty -m \"Commit $n\"; done; mkdir many && cd many && for n in $(seq 400); do echo $n > file$n.txt; done; git add -A . && git -c user.name=a -c user.email=a@b.c commit -qm Many && for n in $(seq 400); do echo more >> file$n.txt; done"])
        try? await model.openFolder(folder)
        await pause(0.8)
        await note("heavy use: before")

        for number in 0..<3 {
            await openFile(folder + "/big\(number).py")
            await pause(0.3)
            await scroll(editor.pane?.scrollView)
        }
        await note("3 files scrolled from top to bottom")
        sayPictures()
        for number in 0..<3 { if let pane = editor.openPanes.first(where: { $0.document.path.hasSuffix("big\(number).py") }) { editor.close(pane) } }
        await note("and closed")

        for number in 0..<24 {
            let path = folder + "/big\(number).py"
            let old = (try? String(contentsOfFile: path, encoding: .utf8)) ?? ""
            try? old.replacingOccurrences(of: "price", with: "amount").write(toFile: path, atomically: true, encoding: .utf8)
        }
        let source = controller.source, store = source.store
        controller.model.settings.sourceInPane = true
        controller.perform(.showSource)
        await wait("source control sees 424 files", found: { "\(store.files.count)" }) { store.files.count == 424 }
        await note("source control open, 424 changed files")
        for round in 1...2 {
            for file in store.files.prefix(24) {
                store.show(file)
                for _ in 0..<40 where store.rows.isEmpty { await pause(0.05) }
                show()
                await pause(0.1)
            }
            await note("each difference looked at, round \(round)")
        }
        await scroll(all(NSScrollView.self, in: controller.sourcePane.view).max { ($0.documentView?.frame.height ?? 0) < ($1.documentView?.frame.height ?? 0) })
        await note("one of 5,000 lines scrolled to its end")
        store.goBack()
        await note("back at the list")
        func longest() -> NSScrollView? {
            all(NSScrollView.self, in: controller.sourcePane.view).max { ($0.documentView?.frame.height ?? 0) < ($1.documentView?.frame.height ?? 0) }
        }
        await scroll(longest())
        await note("424 files scrolled to the last")
        store.tab = .history
        await pause(1)
        await scroll(longest())
        await scroll(longest())
        await note("152 commits scrolled to the first")
        store.tab = .changes
        await note("back at the files")
        for _ in 0..<30 { await store.refresh() }
        await note("asked again 30 times")
        for _ in 0..<20 {
            controller.perform(.showSource)
            await pause(0.35)
        }
        await note("opened and closed 10 times")
        for _ in 0..<6 {
            controller.perform(.sourceInPane)
            await pause(0.4)
        }
        await note("window and pane 3 times")
        for _ in 0..<18 {
            controller.perform(.sourceInPane)
            await pause(0.4)
        }
        await note("window and pane 12 times")
        say("info  objects: " + (await tool("/bin/sh", ["-c", "heap \(getpid()) 2>/dev/null | grep -E 'SourceWindow|DiffTextView|NSHostingView|RowSource' | head -12"])))
        if split.isVisible(.source) { controller.perform(.showSource) }
        source.closeWindow()
        await note("source control closed")
        await pause(8)
        await note("8 s later")
        say(await tool("/usr/bin/footprint", ["-p", String(getpid())]))
        say(await tool("/bin/sh", ["-c", "heap -s -q \(getpid()) 2>/dev/null | head -60"]))
        say(await tool("/bin/sh", ["-c", "leaks \(getpid()) 2>/dev/null | head -60"]))
    }
}
