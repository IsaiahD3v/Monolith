import AppKit
import MonolithKit

/// The panel under the code: a slim row of tabs and the selected terminal.
/// What shows and hides it is decided by `TerminalPanelModel`; the window follows `onWantsVisible`.
@MainActor
final class TerminalPanelViewController: NSViewController {
    /// Show (true) or hide (false) the panel. While this runs, `hasFocus` still says if the terminal had it.
    var onWantsVisible: ((Bool) -> Void)?

    /// A run began or ended, or a tab changed.
    var onStateChanged: (() -> Void)?

    let model: AppModel
    let hub: TerminalHub
    let host: TerminalHostView
    var panel: TerminalPanelModel
    var sessions: [Int: TerminalSession] = [:]
    var tabViews: [Int: TerminalTabView] = [:]

    /// Runs that were asked to stop once. The second time they are killed.
    var asked: Set<Int> = []

    var wasVisible = false
    private var tabsWidth: CGFloat = 0
    let tabRow = NSStackView()
    let tabScroll = NSScrollView()
    let pinButton = NSButton()
    private static let pinnedKey = "terminalPinned"

    init(model: AppModel) {
        self.model = model
        hub = TerminalHub.shared(for: model)
        host = TerminalHostView(settings: model.settings) { Theme.paneBackground }
        panel = TerminalPanelModel(isPinned: UserDefaults.standard.bool(forKey: Self.pinnedKey))
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    var isPinned: Bool {
        get { panel.isPinned }
        set {
            panel.isPinned = newValue
            UserDefaults.standard.set(newValue, forKey: Self.pinnedKey)
            showPin()
        }
    }

    var hasFocus: Bool { host.hasFocus }
    var isRunActive: Bool { panel.currentRun != nil }

    /// The size for a new run.
    var gridSize: (cols: Int, rows: Int) {
        if let session = panel.selectedID.flatMap({ sessions[$0] }) { return session.gridSize }
        return (100, 24)
    }

    /// What is still running, for the question before quitting.
    var busyTitles: [String] {
        panel.tabs.filter { sessions[$0.id]?.isBusy == true }.map(\.title)
    }

    /// In a narrower window the selected tab stays in sight.
    override func viewDidLayout() {
        super.viewDidLayout()
        guard tabScroll.frame.width != tabsWidth else { return }
        tabsWidth = tabScroll.frame.width
        if let tabView = panel.selectedID.flatMap({ tabViews[$0] }) { tabView.scrollToVisible(tabView.bounds) }
    }

    override func loadView() { buildView() }
}
