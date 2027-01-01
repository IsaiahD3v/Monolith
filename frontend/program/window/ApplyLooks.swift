import AppKit
import MonolithKit

/// Takes over changed colours and light or dark mode.
extension MainWindowController {
    func applyLooks() {
        let looks = Theme.looks
        guard looks != appliedLooks, let window else { return }
        appliedLooks = looks
        NSApplication.shared.appearance = looks.lightMode.map { NSAppearance(named: $0 ? .aqua : .darkAqua) } ?? nil
        window.backgroundColor = Theme.paneBackground
        toolbar.applyLooks()
        hideOrShowAgent()
        tree.applyLooks()
        func redraw(_ view: NSView) {
            view.needsDisplay = true
            view.subviews.forEach(redraw)
        }
        if let content = window.contentView { redraw(content) }
    }
}
