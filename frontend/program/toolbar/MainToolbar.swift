import AppKit
import MonolithKit

/// (tree) (open) (new file) | path | (Run) (terminal, looks, source control, agent)
@MainActor
final class MainToolbar: NSObject {
    let toolbar = NSToolbar(identifier: "Monolith")
    let pathControl = PathControl()
    var onRunOrStop: (() -> Void)?

    /// The button of a pane was clicked.
    var onPane: ((SplitLayout.Pane) -> Void)?

    let runButton: NSButton
    let panes: NSSegmentedControl
    private var shownRun: RunControl?
    var shownPanes: [Bool] = []
    /// The panes that have a button, from left to right.
    private(set) var paneOrder: [SplitLayout.Pane] = []

    /// Open is only there until a folder is open. After that it is in the File menu.
    var hasFolder = false {
        didSet { toolbar.items.first { $0.itemIdentifier == Self.open }?.isHidden = hasFolder }
    }

    /// Open and New File.
    var onCommand: ((Command) -> Void)?

    /// For the pop-up below it.
    var runView: NSView { runButton }

    static let tree = NSToolbarItem.Identifier("tree")
    static let open = NSToolbarItem.Identifier("open")
    static let newFile = NSToolbarItem.Identifier("newFile")
    static let path = NSToolbarItem.Identifier("path")
    static let run = NSToolbarItem.Identifier("run")
    static let paneSwitches = NSToolbarItem.Identifier("panes")

    override init() {
        runButton = NSButton(title: "Run", image: Self.symbol("play.fill"), target: nil, action: nil)
        panes = NSSegmentedControl(images: [], trackingMode: .selectAny, target: nil, action: nil)
        super.init()
        runButton.bezelStyle = .toolbar
        runButton.imagePosition = .imageLeading
        runButton.target = self
        runButton.action = #selector(runOrStop)
        runButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 72).isActive = true // Run and Stop alike

        panes.target = self
        panes.action = #selector(switchPane)
        panes.selectedSegmentBezelColor = .systemBlue
        setPanes([.terminal, .looks, .source, .agent])

        toolbar.delegate = self
        toolbar.displayMode = .iconOnly
        toolbar.allowsUserCustomization = false
        toolbar.centeredItemIdentifiers = [Self.path]
        show(run: RunControl())
    }

    func show(run: RunControl) {
        guard run != shownRun else { return }
        shownRun = run
        runButton.title = run.isRunning ? "Stop" : "Run"
        let symbol = Self.symbol(run.isRunning ? "stop.fill" : run.isUseful && !run.canRun ? "arrow.down.circle.fill" : "play.fill")
        // The colour is in the image: a button with a border ignores contentTintColor.
        let accent = NSImage.SymbolConfiguration(paletteColors: [Theme.accent])
        runButton.image = run.isUseful ? symbol.withSymbolConfiguration(accent) ?? symbol : symbol
        runButton.isEnabled = run.isUseful
        runButton.toolTip = run.tooltip
        runButton.setAccessibilityLabel(run.isRunning ? "Stop" : "Run")
    }

    /// Which panes have a button.
    func setPanes(_ order: [SplitLayout.Pane]) {
        guard order != paneOrder else { return }
        paneOrder = order
        panes.segmentCount = order.count
        for (segment, pane) in order.enumerated() {
            let (symbol, name, keys): (String, String, String) = switch pane {
            case .terminal: ("terminal", "Terminal", "⌘J")
            case .looks: ("accessibility", "Looks", "⌘K")
            case .source: ("arrow.triangle.branch", "Source Control", "⌘U")
            case .agent: ("light.beacon.max", "Coding Agent", "⌘I")
            case .tree: ("sidebar.left", "File Tree", "⌘T")
            }
            panes.setImage(Self.symbol(symbol, name), forSegment: segment)
            panes.setToolTip("\(name) (\(keys))", forSegment: segment)
            panes.setSelected(false, forSegment: segment)
        }
        shownPanes = order.map { _ in false }
        panes.sizeToFit()
        panes.invalidateIntrinsicContentSize()
    }

    func show(isVisible: (SplitLayout.Pane) -> Bool) {
        shownPanes = paneOrder.map(isVisible)
        for (segment, on) in shownPanes.enumerated() where panes.isSelected(forSegment: segment) != on {
            panes.setSelected(on, forSegment: segment)
        }
    }

    /// The path gets what the buttons leave.
    func show(path: String?, windowWidth: CGFloat) {
        let leading: CGFloat = 80 + (hasFolder ? 2 : 3) * 46 + 24 // window buttons, tree, open and new file, gaps
        let trailing = runButton.fittingSize.width + panes.fittingSize.width + 120 // buttons, gaps and the path's own edge
        let room = PathFitting.room(window: Double(windowWidth), leading: Double(leading), trailing: Double(trailing))
        pathControl.show(path: path, room: CGFloat(room.rounded(.down)))
    }

    /// The colour of Run may have changed.
    func applyLooks() {
        guard let run = shownRun else { return }
        shownRun = nil
        show(run: run)
        pathControl.applyLooks()
    }
}
