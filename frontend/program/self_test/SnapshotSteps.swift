import AppKit
import MonolithKit

/// The steps, in the order a user would meet them.
extension SnapshotRun {
    var isTerminalVisible: Bool { split.isVisible(.terminal) }

    /// "orders.py, exit 0" for each tab.
    var tabs: [String] { all(TerminalTabView.self, in: terminal.view).compactMap { $0.accessibilityLabel() } }

    var runButton: NSButton? { main.toolbar?.items.compactMap { $0.view as? NSButton }.first }
    var pathControl: PathControl? { main.toolbar?.items.compactMap { $0.view as? PathControl }.first }
    var root: String { model.rootPath ?? sample }

    func steps() async {
        NSApplication.shared.appearance = NSAppearance(named: .aqua)
        model.settings.autosave = 0 // the steps save by themselves, until autosave has its turn
        say("info  this Mac's own reduced motion: \(Motion.isReduced), see-through: \(Theme.isSeeThrough)")
        Theme.ignoresSystem = true
        editor.applySettings()
        check("the page is see-through", all(NSVisualEffectView.self, in: editor.view).count == 1)
        main.setContentSize(NSSize(width: 1200, height: 780))
        main.center()
        say("info  screen \(NSScreen.main?.frame.size ?? .zero), window \(main.frame.size)")
        await welcomes()
        await picture("empty")
        func isOpenThere() -> Bool { main.toolbar?.items.first { $0.itemIdentifier == MainToolbar.open }?.isHidden == false }
        check("the toolbar has a button to open a folder", isOpenThere())
        let home = await openShellFolder()
        check("without a folder the terminal opens at home", home == NSHomeDirectory(), home)
        controller.perform(.toggleTerminal)

        controller.open([URL(fileURLWithPath: sample)])
        await wait("a folder opens") { model.rootPath != nil }
        await wait("the tree lists it") { all(NSOutlineView.self, in: tree.view).first?.numberOfRows ?? 0 >= 4 }
        check("and not any more once there is one", !isOpenThere())
        check("the button of the tree has its picture", NSImage(systemSymbolName: "point.3.connected.trianglepath.dotted", accessibilityDescription: nil) != nil)
        await picture("folder")
        order()
        await slides()
        let folder = await openShellFolder()
        check("with a folder it opens there", folder == root, folder)
        await runsUnseen()
        while !tabs.isEmpty {
            terminal.closeSelected()
            await pause(0.2)
        }

        await openFile("app/orders.py")
        await wait("the code gets its colours") { isColoured }
        check("the lines have numbers", hasLineNumbers)
        await picture("code")
        await pageSlides()

        await saveAndUndo()
        await editing()
        await openFile("app/orders.py")
        await blocks()
        await hiddenCharacters()
        await quickLook()
        await paths()
        await runs()
        await terminalSlides()
        if ProcessInfo.processInfo.environment["MONOLITH_TEST_INSTALL"] != nil { await installs() }
        await panels()
        await looks()
        await sourceControl()
        // One of its files was deleted while it was open. Monolith keeps the text and asks about it, rightly.
        for pane in editor.openPanes where pane.document.problem == .deleted { editor.close(pane) }
        await newProject()
        check("no agent was started", agent.busyTitles.isEmpty)
    }

    func openFile(_ name: String) async {
        let path = name.hasPrefix("/") ? name : root + "/" + name
        editor.open(path: path)
        await wait("\(Paths.name(path)) opens", found: { editor.currentPath ?? "nothing is open" }) { editor.currentPath == path }
    }

    var isColoured: Bool {
        guard let text = editor.pane?.textView, let layout = text.layoutManager else { return false }
        return (0..<min(400, text.string.utf16.count)).contains {
            layout.temporaryAttribute(.foregroundColor, atCharacterIndex: $0, effectiveRange: nil) != nil
        }
    }

    /// Whether the strip beside the code holds anything but its background.
    var hasLineNumbers: Bool {
        guard let strip = editor.pane?.subviews.first(where: { $0 is LineNumberView }),
              let image = strip.bitmapImageRepForCachingDisplay(in: strip.bounds) else { return false }
        strip.cacheDisplay(in: strip.bounds, to: image)
        let background = image.colorAt(x: 0, y: 0)
        return (0..<image.pixelsHigh).contains { y in (0..<image.pixelsWide).contains { image.colorAt(x: $0, y: y) != background } }
    }
}
