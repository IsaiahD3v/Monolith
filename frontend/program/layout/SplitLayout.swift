import AppKit
import MonolithKit

/// File tree | code over terminal | coding agent, or source control or the looks in its place. Only the code stretches with the
/// window. Sizes are remembered for all folders; the window remembers what is visible for each folder.
@MainActor
final class SplitLayout: NSSplitViewController {
    enum Pane: CaseIterable { case tree, terminal, agent, source, looks }

    /// The code gets wider or narrower by so much while a pane slides. Nil: it is done.
    var onSlide: ((CGFloat?) -> Void)?
    /// The same for the terminal: how much more height there will be in the end, or 0 for less.
    var onTerminalSlide: ((CGFloat?) -> Void)?

    /// The places that open and close.
    enum Part: CaseIterable { case tree, terminal, side }

    /// The user dragged a divider so far that a pane closed, or dragged it open again.
    var onDragged: ((Pane, Bool) -> Void)?

    let editor: NSViewController
    let settings: Settings
    let centre = NSSplitViewController()
    let sidePane: SidePane
    let panes: [Part: SlidingPane]
    private let items: [Part: NSSplitViewItem]
    var side = RightSide()

    /// What is open, or about to be: a pane that slides out counts as closed.
    var open: Set<Part> = []

    var motions: [Part: Motion] = [:]

    /// How large the panes that slide will be.
    var ends: [Part: CGFloat] = [:]

    /// Sizes aren't remembered while Monolith itself changes them, nor before the window is shown.
    var isBusy = true

    var isStarted = false

    init(tree: NSViewController, editor: NSViewController, terminal: NSViewController, agent: NSViewController, source: NSViewController,
         looks: NSViewController, settings: Settings) {
        self.settings = settings
        self.editor = editor
        sidePane = SidePane([.agent: agent, .source: source, .looks: looks])
        let panes: [Part: SlidingPane] = [.tree: SlidingPane(tree, from: .left), .terminal: SlidingPane(terminal, from: .bottom),
                                          .side: SlidingPane(sidePane, from: .right)]
        self.panes = panes
        items = panes.mapValues { NSSplitViewItem(viewController: $0) }
        super.init(nibName: nil, bundle: nil)

        for (part, item) in items {
            item.minimumThickness = Self.least(part)
            item.holdingPriority = NSLayoutConstraint.Priority(rawValue: 260) // more than the code's 250: the code gives way first
            item.canCollapse = true
            item.isCollapsed = true
        }
        let editorItem = NSSplitViewItem(viewController: editor)
        editorItem.minimumThickness = 120
        let centreItem = NSSplitViewItem(viewController: centre)
        centreItem.minimumThickness = 340

        centre.splitView.isVertical = false
        centre.splitView.dividerStyle = .thin
        centre.addSplitViewItem(editorItem)
        centre.addSplitViewItem(item(.terminal))
        splitView.isVertical = true
        splitView.dividerStyle = .thin
        addSplitViewItem(item(.tree))
        addSplitViewItem(centreItem)
        addSplitViewItem(item(.side))

        for view in [splitView, centre.splitView] {
            NotificationCenter.default.addObserver(self, selector: #selector(resized), name: NSSplitView.didResizeSubviewsNotification, object: view)
        }
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    /// Call once, after the window has its size.
    func start() {
        isBusy = false
        isStarted = true
    }

    func isVisible(_ pane: Pane) -> Bool {
        switch pane {
        case .tree: open.contains(.tree)
        case .terminal: open.contains(.terminal)
        case .agent: side.shown == .agent
        case .source: side.shown == .source
        case .looks: side.shown == .looks
        }
    }

    /// The agent also counts as open while something lies over it.
    var isAgentOpen: Bool {
        get { side.agent }
        set {
            side.agent = newValue
            showSide()
        }
    }

    func setVisible(_ pane: Pane, _ visible: Bool) {
        guard isVisible(pane) != visible else { return }
        switch pane {
        case .tree: slide(.tree, visible)
        case .terminal: slide(.terminal, visible)
        case .agent: toggle(.agent)
        case .source: toggle(.source)
        case .looks: toggle(.looks)
        }
    }

    var isSourceOpen: Bool {
        get { side.source }
        set {
            side.source = newValue
            showSide()
        }
    }

    var hidesAgent: Bool {
        get { side.hidesAgent }
        set {
            side.hidesAgent = newValue
            showSide()
        }
    }

    private func toggle(_ pane: RightSide.Pane) {
        side.toggle(pane)
        showSide()
    }

    private func showSide() {
        if let shown = side.shown {
            sidePane.show(shown, animated: isStarted && open.contains(.side))
        }
        slide(.side, side.shown != nil)
    }

    func item(_ part: Part) -> NSSplitViewItem { items[part]! }
}
