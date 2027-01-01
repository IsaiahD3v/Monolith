import AppKit
import MonolithKit

/// Two files side by side, and never more. Each fills its half: no page, no zoom, only the text size counts.
extension EditorViewController {
    /// Shows the file used before this one beside it. Back to one, the selected one goes and the other stays. The one
    /// that went is the first to come back.
    func toggleSideBySide() {
        if isSideBySide { return close(active) }
        guard let pane, let other = panes.first(where: { $0 !== pane }) else { return NSSound.beep() }
        split(newOnLeft: false)
        show(other)
        allowPinching()
        focusEditor()
    }

    /// The document stays open, as with any file that another one takes the place of.
    private func close(_ side: EditorSlot) {
        guard let other = slots.first(where: { $0 !== side }) else { return }
        join(keeping: other)
        if let pane { used(pane) }
    }

    /// Makes room for a second file, and has the next one open there.
    func split(newOnLeft: Bool) {
        pane?.endPinch()
        model.settings.isSideBySide = true
        let split = NSSplitView()
        split.isVertical = true
        split.dividerStyle = .thin
        let second = EditorSlot()
        active.removeFromSuperview()
        slots = newOnLeft ? [second, active] : [active, second]
        for slot in slots {
            slot.translatesAutoresizingMaskIntoConstraints = false
            split.addArrangedSubview(slot)
            slot.onClose = { [weak self, weak slot] in if let slot { self?.close(slot) } }
            slot.widthAnchor.constraint(greaterThanOrEqualToConstant: 120).isActive = true
        }
        splitView = split
        fill(view, with: split)
        view.layoutSubtreeIfNeeded()
        split.setPosition((view.bounds.width - split.dividerThickness) / 2, ofDividerAt: 0)
        active = second
    }

    /// Back to one. The document on the other side stays open.
    func join(keeping slot: EditorSlot) {
        guard isSideBySide else { return }
        for other in slots where other !== slot {
            other.pane?.hidden()
            other.clear()
        }
        slots.forEach { $0.onClose = nil }
        slots = [slot]
        active = slot
        slot.removeFromSuperview()
        splitView?.removeFromSuperview()
        splitView = nil
        fill(view, with: slot)
        model.settings.isSideBySide = false
        allowPinching()
        focusEditor()
        onStateChanged?()
    }
}
