import AppKit
import MonolithKit

/// The centre of the window: the open document, or a calm page when there is none. Two of them side by side if
/// the user wants. All commands go to the one that had the focus last.
///
/// Several documents stay open in memory, each in a `CodePane`. Only unedited ones are ever let go of.
@MainActor
final class EditorViewController: NSViewController {
    /// The file on show, its edited state or its language changed.
    var onStateChanged: (() -> Void)?

    /// The user clicked in the code. Called when the button is up again.
    var onCodeClicked: (() -> Void)?

    static let mostDocuments = 12

    /// Of those, as many keep their layout, so that going back and forth between them costs nothing.
    static let mostAwake = 3
    let model: AppModel

    /// What is on show: one, or two side by side.
    var slots: [EditorSlot]

    var active: EditorSlot
    var splitView: NSSplitView?

    /// Shows where a dragged file would open.
    var dropMark: NSView?

    /// The open documents, the one used last first.
    var panes: [CodePane] = []

    var opening: Task<Void, Never>?

    /// The save that met a change by another program. Keep Mine then goes on with it.
    var mustSaveAfterKeeping: ObjectIdentifier?

    // For features/getting_around.
    var jumps = JumpStack()

    /// While Control is held after Control-Tab.
    var cycle: RecentCycle?

    // For features/autosave and features/crash_recovery.
    /// How the files here were read.
    lazy var readAs = model.settings.reading

    lazy var autosave = AfterEdit(.seconds(model.settings.autosave)) { [weak self] in await self?.saveQuietly() }

    lazy var journaling = AfterEdit(.seconds(1)) { [weak self] in self?.writeJournals() }

    /// Made when a setting or a command asks for them.
    lazy var checker = CodeChecker(model.client)
    lazy var formatter = CodeFormatter(model.client)

    var replacePanel: ReplacePanel?

    // The small panel that finds something, see AskInPicker.swift.
    var picker: PickerPanel?

    var search: Task<Void, Never>?
    var hover: Task<Void, Never>?

    /// The definitions of the name that Command is held over.
    var lookup: (name: String, range: NSRange, task: Task<[SymbolFind.Symbol]?, Never>)?

    init(model: AppModel) {
        self.model = model
        let first = EditorSlot()
        slots = [first]
        active = first
        super.init(nibName: nil, bundle: nil)
        model.onEvent(FsChanged.self) { [weak self] in self?.filesChanged($0) }
        model.onEvent(CoreRestarted.self) { [weak self] _ in self?.coreRestarted() }
        Attention.shared.onSeen.append { [weak self] in self?.cameOnScreen() }
        model.onRootChange { [weak self] in self?.folderChanged($0) }
        NotificationCenter.default.addObserver(self, selector: #selector(becameActive),
                                               name: NSApplication.didBecomeActiveNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(displayOptionsChanged),
                                                          name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func loadView() {
        let page = PageView(frame: NSRect(x: 0, y: 0, width: 700, height: 500))
        fill(page, with: active)
        view = page
        showEmpty()
    }

    func fill(_ page: NSView, with content: NSView) {
        content.translatesAutoresizingMaskIntoConstraints = false
        page.addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: page.topAnchor),
            content.bottomAnchor.constraint(equalTo: page.bottomAnchor),
            content.leadingAnchor.constraint(equalTo: page.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: page.trailingAnchor),
        ])
    }

    var pane: CodePane? { active.pane }
    var currentPath: String? { active.path }
    var currentLanguage: String? { pane?.document.language }
    var currentLine: Int { pane?.currentLine ?? 1 }
    var isEdited: Bool { pane?.document.isEdited ?? false }
    var hasTextOpen: Bool { pane != nil }

    /// Every open document with text that isn't saved. The app must not quit without asking about these.
    var editedPaths: [String] { panes.filter { $0.document.isEdited }.map { $0.document.path } }

    /// The other open documents, the one used last first.
    var otherPaths: [String] { panes.map { $0.document.path }.filter { $0 != currentPath } }

    /// Autosave is about to write it, so there is nothing to tell the user.
    var savesByItself: Bool { model.settings.autosave > 0 && pane?.document.canAutosave == true && pane?.document.problem == nil }

    var hasFocusInCode: Bool { pane.map { view.window?.firstResponder === $0.textView } ?? false }
    var isSideBySide: Bool { slots.count > 1 }
    func slot(of pane: CodePane) -> EditorSlot? { slots.first { $0.pane === pane } }

    func focusEditor() {
        view.window?.makeFirstResponder(pane?.textView ?? view)
    }

    var hasFocus: Bool {
        guard let focused = view.window?.firstResponder as? NSView else { return false }
        return focused.isDescendant(of: view)
    }

    /// A pane beside the code begins to slide: this much wider or narrower the code will be. Nil: it has arrived.
    /// The lines on a page are made anew when there is least room, so at the start or at the end: they never stick out
    /// of the page, which grows or shrinks with the pane.
    func widthWillChange(by change: CGFloat?) {
        for pane in slots.compactMap(\.pane) {
            if let change {
                let room = pane.scrollView.contentView.frame.width, end = room + change / CGFloat(slots.count)
                pane.roomAhead = pane.textView.sheet == nil ? end : min(pane.roomAhead ?? room, room, end)
                pane.keepingPlace { pane.applyShape() }
            } else {
                pane.roomAhead = nil
                pane.keepingPlace { pane.resized() }
            }
        }
    }

    /// The terminal begins to slide, and leaves this much more height to the code in the end. Nil: it has arrived.
    func heightWillChange(by change: CGFloat?) {
        guard let change else { return panes.forEach { $0.heldHeight = nil } } // also one that left the screen meanwhile
        for pane in slots.compactMap(\.pane) {
            // At the end of a long text there is nothing below it to show, so it has to move with every frame.
            let seen = pane.textView.visibleRect, end = pane.textView.frame.height
            if seen.minY > 0, seen.maxY + change / pane.scrollView.magnification > end { continue }
            pane.heldHeight = max(pane.heldHeight ?? 0, pane.bounds.height + change)
        }
    }

    /// Every open document, for autosave.
    var openPanes: [CodePane] { panes }
}
