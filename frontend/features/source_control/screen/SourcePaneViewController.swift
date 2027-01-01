import AppKit
import MonolithKit
import SwiftUI

/// Source control in the pane on the right. What it shows is only there while it can be seen.
@MainActor
final class SourcePaneViewController: NSViewController {
    private let source: SourceControl
    private var content: NSView?

    init(_ source: SourceControl) {
        self.source = source
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func loadView() {
        let view = SeenView()
        view.onSeen = { [weak self] in self?.seen($0) }
        self.view = view
    }

    private func seen(_ isSeen: Bool) {
        guard isSeen != (content != nil) else { return }
        if isSeen {
            let content = NSHostingView(rootView: SourceView(store: source.store, isWide: false) { [weak self] in self?.source.onMove?(false) })
            content.sizingOptions = [] // the pane decides how wide it is
            content.frame = view.bounds
            content.autoresizingMask = [.width, .height]
            view.addSubview(content)
            self.content = content
            source.seen(true, isWide: false)
        } else {
            content?.removeFromSuperview()
            content = nil
            // In the window it may be seen all the same.
            if !source.isWindowOpen { source.seen(false, isWide: false) }
        }
    }
}

/// Says whether it is on screen: neither hidden, nor in a hidden pane.
private final class SeenView: NSView {
    var onSeen: ((Bool) -> Void)?

    private func look() { onSeen?(window != nil && !isHiddenOrHasHiddenAncestor) }

    override func viewDidHide() {
        super.viewDidHide()
        look()
    }

    override func viewDidUnhide() {
        super.viewDidUnhide()
        look()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        look()
    }
}
