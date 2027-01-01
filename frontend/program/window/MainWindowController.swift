import AppKit
import MonolithKit

/// The one window: puts the panes together and carries out the commands.
@MainActor
final class MainWindowController: NSWindowController, NSWindowDelegate {
    let model: AppModel
    let editor: EditorViewController
    let terminal: TerminalPanelViewController
    let agent: AgentPaneViewController
    let looks: LooksPaneViewController
    let source: SourceControl
    let tree: FileTreeViewController
    let split: SplitLayout
    let toolbar = MainToolbar()
    var run = RunControl()
    var detection: Task<Void, Never>?
    var wasEdited = false
    var toldAboutCore = false
    var appliedLooks: Looks?
    var keyMonitor: Any?
    let installPopover = InstallPopover()

    /// Languages whose installation was offered since the start.
    var offered: Set<String> = []

    /// Until the user has chosen, see StartWithWelcome.swift.
    var welcomeWindow: WelcomeWindow?
    lazy var shortcutsWindow = ShortcutsWindow()
    lazy var settingsWindow = SettingsWindow(model: model)
    lazy var formattingWindow = FormattingWindow(model: model) { [weak self] in await self?.editor.formatNow() ?? "" }
    let quickLook: HoldToLook
    let sourcePane: SourcePaneViewController

    init(model: AppModel) {
        self.model = model
        editor = EditorViewController(model: model)
        terminal = TerminalPanelViewController(model: model)
        agent = AgentPaneViewController(model: model)
        tree = FileTreeViewController(model: model)
        looks = LooksPaneViewController(model: model)
        quickLook = HoldToLook(tree)
        source = SourceControl(model: model)
        sourcePane = SourcePaneViewController(source)
        split = SplitLayout(tree: tree, editor: editor, terminal: terminal, agent: agent, source: sourcePane, looks: looks, settings: model.settings)

        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1200, height: 780),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        super.init(window: window)
        window.title = "Monolith"
        window.titleVisibility = .hidden // the path in the toolbar says it
        window.toolbarStyle = .unified
        window.toolbar = toolbar.toolbar
        window.titlebarAppearsTransparent = true // the toolbar takes the window's own colour
        window.titlebarSeparatorStyle = .line
        window.backgroundColor = Theme.paneBackground
        window.isRestorable = false
        window.isReleasedWhenClosed = false
        window.contentViewController = split
        let room = NSScreen.main?.visibleFrame.size ?? NSSize(width: 1280, height: 860)
        window.setContentSize(NSSize(width: min(1200, room.width - 40), height: min(780, room.height - 80)))
        window.contentMinSize = NSSize(width: 760, height: 450) // all panes at their smallest
        window.delegate = self
        window.registerForDraggedTypes([.fileURL]) // see DropFiles.swift
        if !window.setFrameUsingName("Monolith") { window.center() }
        _ = window.setFrameAutosaveName("Monolith")
        model.window = window
        connect()
        window.layoutIfNeeded()
        quickLook.start()
        // As it will be once the last folder is open, so that nothing jumps.
        let first = model.settings.lastFolder.map { model.settings.folderState($0) } ?? FolderState()
        split.hidesAgent = model.settings.looks.hidesAgent
        split.isAgentOpen = first.agentVisible
        split.isSourceOpen = first.sourceVisible == true && model.settings.sourceInPane
        split.setVisible(.tree, first.treeVisible)
        split.start()
        applyLooks()
        refresh()
    }

    required init?(coder: NSCoder) { fatalError("not used") }
    func windowDidResize(_ notification: Notification) { updatePathWidth() }

    /// Closing this window quits, which asks about unsaved text first. Closing Settings doesn't.
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        NSApplication.shared.terminate(nil)
        return false
    }

    /// The app came to the front: files and tools may have changed.
    func appBecameActive() {
        if model.rootPath != nil { tree.refresh() }
        lookForMissing()
        source.refreshSoon()
    }
}
