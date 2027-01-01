import AppKit
import MonolithKit

/// The place where one terminal at a time is shown. The others are not in the window at all,
/// so they never draw and SwiftTerm's timers and mouse monitors for them are off.
@MainActor
final class TerminalHostView: NSView {
    private let settings: Settings
    /// Asked again after the looks changed.
    private let background: () -> NSColor
    private(set) var session: TerminalSession?
    private var wantsFocus = false

    init(settings: Settings, background: @escaping () -> NSColor) {
        self.settings = settings
        self.background = background
        super.init(frame: .zero)
        wantsLayer = true
        settings.onChange { [weak self] in
            self?.applyStyle()
            self?.needsDisplay = true
        }
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    func show(_ new: TerminalSession?) {
        guard new !== session else { return }
        takeOut()
        session = new
        wantsFocus = false
        if !isHiddenOrHasHiddenAncestor { putIn() }
    }

    /// If the pane is still hidden, the terminal gets the focus when it shows.
    func focus() {
        wantsFocus = true
        takeFocus()
    }

    private func takeFocus() {
        guard wantsFocus, let session, let window, session.view.superview === self else { return }
        wantsFocus = false
        window.makeFirstResponder(session.view)
    }

    private func putIn() {
        guard let session, session.view.superview !== self else { return }
        applyStyle()
        addSubview(session.view)
        place()
        takeFocus()
    }

    /// What is out of sight needs no picture. It draws itself again when it comes back.
    private func takeOut() {
        guard let view = session?.view, view.superview === self else { return }
        view.removeFromSuperview()
        FreeMemory.dropPictures(of: view)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        takeFocus()
    }

    // Called too when a pane around this view is hidden or shown.
    override func viewDidHide() {
        super.viewDidHide()
        takeOut()
    }

    override func viewDidUnhide() {
        super.viewDidUnhide()
        putIn()
    }

    var hasFocus: Bool {
        guard let focused = window?.firstResponder as? NSView else { return false }
        return focused.isDescendant(of: self)
    }

    override func layout() {
        super.layout()
        place()
    }

    /// While a pane folds away it gets very small. The terminal keeps its size then, because
    /// wrapping its text to a few columns and back would spoil it.
    private func place() {
        let area = bounds.insetBy(dx: 10, dy: 6)
        guard let view = session?.view, area.width >= 80, area.height >= 40, view.frame != area else { return }
        view.frame = area
    }

    private func applyStyle() {
        session?.apply(TerminalStyle(font: Theme.terminalFont(settings),
                                     colors: TerminalColors(background: background(), appearance: effectiveAppearance)))
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyStyle()
        needsDisplay = true
    }

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() { layer?.backgroundColor = background().cgColor }
}
