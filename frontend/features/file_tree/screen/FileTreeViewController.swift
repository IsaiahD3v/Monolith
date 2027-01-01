import AppKit
import MonolithKit

/// The left pane: the open folder as a tree, read one folder at a time.
/// `TreeModel` decides what is listed and which rows change; this class carries it out.
@MainActor
final class FileTreeViewController: NSViewController {
    /// A file was clicked. If this isn't set, `model.openFile` is used.
    var onOpenFile: ((String) -> Void)?

    enum Typing {
        case rename(TreeNode)
        case create(TreeNode, isFolder: Bool)
    }

    let model: AppModel
    var tree: TreeModel?
    var typing: Typing?
    var isRestoring = false
    var revealCount = 0
    var dragged: [TreeNode] = []
    let fileUndo = UndoManager()
    let titleLabel = NSTextField(labelWithString: "")
    let message = NSTextField(wrappingLabelWithString: "")
    let outline = TreeOutlineView()
    let scroll = NSScrollView()
    let emptyState = NSStackView()
    var scrollToBottom: NSLayoutConstraint?
    var scrollToMessage: NSLayoutConstraint?

    init(model: AppModel) {
        self.model = model
        super.init(nibName: nil, bundle: nil)
        model.onRootChange { [weak self] root in self?.show(root: root) }
        model.onEvent(FsChanged.self) { [weak self] event in
            guard let self, let tree else { return }
            // Later the tree lists again what it shows, so the changes themselves needn't be kept.
            guard Attention.shared.level == .using else { return Attention.shared.wait("tree") { [weak self] in self?.refresh() } }
            carryOut(tree.changed(paths: event.changes.map(\.path), overflow: event.overflow))
        }
        model.onEvent(CoreRestarted.self) { [weak self] _ in self?.refresh() }
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    /// The font of the names may have changed.
    func applyLooks() {
        guard isViewLoaded, typing == nil else { return }
        outline.reloadData(forRowIndexes: IndexSet(integersIn: 0..<outline.numberOfRows), columnIndexes: IndexSet(integer: 0))
    }

    /// Lists everything on show again. Rows that stayed the same are not drawn again.
    func refresh() {
        if let tree { carryOut(tree.refreshAll()) }
    }

    // The menu's Undo and Redo reach this while the tree has the focus.
    @objc func undo(_ sender: Any?) { fileUndo.undo() }

    @objc func redo(_ sender: Any?) { fileUndo.redo() }
    override func loadView() { buildView() }
}
