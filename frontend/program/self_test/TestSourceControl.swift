import AppKit
import MonolithKit

/// Git in its window and in the pane, with a repository made for it.
extension SnapshotRun {
    func sourceControl() async {
        let source = controller.source, store = source.store
        main.setContentSize(NSSize(width: 1200, height: 780))
        for name in ["plus.square.fill", "dot.square.fill", "minus.square.fill", "arrow.right.square.fill", "exclamationmark.triangle.fill", "arrow.triangle.branch",
                     "icloud.and.arrow.up", "arrow.triangle.2.circlepath", "sidebar.right", "macwindow", "light.beacon.max", "shippingbox",
                     "person.crop.circle", "wifi.exclamationmark", "lock.fill"] {
            if NSImage(systemSymbolName: name, accessibilityDescription: nil) == nil { check("macOS has the picture \(name)", false) }
        }
        check("source control is always in the toolbar", main.toolbar?.items.contains { ($0.view as? NSSegmentedControl)?.segmentCount == 4 } == true)
        controller.model.settings.sourceInPane = false
        controller.perform(.showSource)
        await wait("source control opens") { source.isWindowOpen && store.status != nil }
        check("the folder has none yet", store.status?.root == nil && store.status?.git == true)
        await picture("source-start", of: source.windowForPictures)

        store.start()
        await wait("it starts", found: { store.problem ?? "" }) { !store.isBusy && store.status?.root != nil && !store.files.isEmpty }
        // This Mac's own name stays as it is: only this repository knows the other one.
        for (key, value) in [("user.name", "Ada Lovelace"), ("user.email", "ada@example.com")] { _ = await tool("/usr/bin/git", ["-C", root, "config", key, value]) }
        store.title = "Open the corner shop"
        store.makeCommit()
        await wait("everything is committed", found: { store.problem ?? "\(store.files.count) files" }) { !store.isBusy && store.files.isEmpty && store.last != nil }
        await picture("source-clean", of: source.windowForPictures)

        await sourceRests()
        let file = root + "/app/orders.py"
        let old = (try? String(contentsOfFile: file, encoding: .utf8)) ?? ""
        try? (old.replacingOccurrences(of: "return ", with: "return 1 * ") + "\n\nprint(\"closed\")\n").write(toFile: file, atomically: true, encoding: .utf8)
        try? "# Opening hours\n\nFrom nine to five.\n".write(toFile: root + "/hours.md", atomically: true, encoding: .utf8)
        try? FileManager.default.removeItem(atPath: root + "/web/invoice.ts")
        await wait("it sees what changed by itself", found: { store.files.map(\.path).joined(separator: "; ") }) { store.files.count == 3 }
        if let changed = store.files.first(where: { $0.path == "app/orders.py" }) { store.show(changed) }
        await wait("and shows it line by line") { store.rows.contains { $0.kind == .added } && store.rows.contains { $0.kind == .removed } }
        store.leftOut = ["hours.md"]
        store.title = "Close at five"
        await picture("source-changes", of: source.windowForPictures)

        store.makeCommit()
        await wait("only what is ticked is committed", found: { store.problem ?? store.files.map(\.path).joined(separator: "; ") }) { !store.isBusy && store.files.map(\.path) == ["hours.md"] }
        store.undoCommit()
        await wait("and can be taken back", found: { store.problem ?? "" }) { !store.isBusy && store.files.count == 3 && store.title == "Close at five" }
        store.makeCommit()
        await wait("and made again") { !store.isBusy && store.files.isEmpty }
        store.tab = .history
        await wait("the history has both", found: { "\(store.commits.count)" }) { store.commits.count == 2 && !store.rows.isEmpty }
        await picture("source-history", of: source.windowForPictures)
        _ = await tool("/usr/bin/git", ["-C", root, "switch", "-c", "evening"])
        await wait("it hears of what Git does elsewhere", found: { store.status?.branch ?? "" }) { store.status?.branch == "evening" && store.branches.count == 2 }

        store.tab = .changes
        try? "print(1)\n".write(toFile: root + "/app/new.py", atomically: true, encoding: .utf8)
        await wait("a new file shows up") { store.files.count == 1 }
        if let new = store.files.first { store.discard(new) }
        await wait("discarding takes it to the Trash", found: { store.problem ?? "" }) { !store.isBusy && store.files.isEmpty && !FileManager.default.fileExists(atPath: root + "/app/new.py") }
        try? "print(1)\n".write(toFile: root + "/app/new.py", atomically: true, encoding: .utf8)

        controller.perform(.sourceInPane)
        await wait("it moves to the pane", found: { "\(source.isWindowOpen), \(split.isVisible(.source))" }) { !source.isWindowOpen && split.isVisible(.source) && store.files.count == 1 }
        await picture("source-pane")
        if let new = store.files.first { store.show(new) }
        await wait("the pane shows a file") { !store.rows.isEmpty }
        await picture("source-pane-file")
        controller.perform(.sourceInPane)
        await wait("and back to its window") { source.isWindowOpen && !split.isVisible(.source) }
        await otherFolder(source)
        await gitHub(source)
        source.closeWindow()
        check("closed, it asks nothing more", !store.isSeen)
    }

    /// Another folder has another repository, or none.
    private func otherFolder(_ source: SourceControl) async {
        let store = source.store, first = root, second = (first as NSString).deletingLastPathComponent + "/Harbour", third = second + " without"
        for folder in [second, third] { try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true) }
        try? "Ferries\n".write(toFile: second + "/times.txt", atomically: true, encoding: .utf8)
        _ = await tool("/usr/bin/git", ["-C", second, "init", "-q", "-b", "harbour"])
        _ = await tool("/usr/bin/git", ["-C", second, "remote", "add", "origin", "https://github.com/ada/harbour.git"])
        func opens(_ folder: String) async {
            controller.open([URL(fileURLWithPath: folder)])
            await wait("\(Paths.name(folder)) opens") { model.rootPath == folder }
        }
        await opens(second)
        await wait("source control follows to the other repository", found: { "\(store.status?.root ?? "none"), \(store.status?.github ?? "")" }) {
            store.status?.root == second && store.status?.github == "ada/harbour" && store.files.map(\.path) == ["times.txt"]
        }
        await picture("source-other-folder", of: source.windowForPictures)
        await opens(third)
        await wait("and says when there is none") { store.status != nil && store.status?.root == nil }
        await opens(first)
        await wait("and back to the first") { store.status?.root == first && store.status?.branch == "evening" }
    }

    /// As far as anybody gets without an account: to GitHub's own code. What comes after is shown with made-up names.
    private func gitHub(_ source: SourceControl) async {
        let store = source.store, gitHub = store.gitHub
        store.open(.open)
        await wait("GitHub says who is signed in", found: { "\(gitHub.state)" }) { gitHub.state == .signedOut || gitHub.login != nil }
        if gitHub.login != nil {
            // On somebody's own Mac. Their account is none of the test's business.
            say("info  somebody is signed in to GitHub here, so signing in isn't tried")
            gitHub.state = .signedOut
            await picture("github-sign-in", of: source.windowForPictures)
        } else {
            await picture("github-sign-in", of: source.windowForPictures)
            gitHub.signIn()
            await wait("GitHub sends a code to type", found: { "\(gitHub.state), \(gitHub.problem ?? "")" }) { if case .waiting(_?) = gitHub.state { true } else { false } }
            gitHub.cancel()
            check("and it can be cancelled", gitHub.state == .signedOut)
        }
        gitHub.state = .waiting(code: "AB12-CD34")
        await picture("github-code", of: source.windowForPictures)
        gitHub.repositories = [Repository(name: "ada/corner-shop", private: true, pushed: "2027-01-01T08:00:00Z", branch: "main", about: "Orders and invoices of the shop"),
                               Repository(name: "ada/weather", pushed: "2026-11-20T08:00:00Z", branch: "main"),
                               Repository(name: "harbour/timetable", pushed: "2026-10-02T08:00:00Z", branch: "trunk", about: "When the ferries leave")]
        gitHub.state = .signedIn("ada")
        if let first = gitHub.repositories?.first { store.pick(first) }
        await picture("github-choose", of: source.windowForPictures)
        store.open(.publish)
        gitHub.state = .signedIn("ada")
        await picture("github-publish", of: source.windowForPictures)
        gitHub.state = .signedOut
        store.closePage()
    }
}
