import AppKit
import MonolithKit

/// What a click on each button does.
extension MainToolbar {
    @objc func switchTree() { onPane?(.tree) }
    @objc func openClicked() { onCommand?(.open) }
    @objc func newFileClicked() { onCommand?(.newFile) }
    @objc func runOrStop() { onRunOrStop?() }

    /// A click has already switched its segment, so the one that differs is the one clicked.
    @objc func switchPane() {
        for (segment, pane) in paneOrder.enumerated()
        where panes.isSelected(forSegment: segment) != shownPanes[segment] {
            onPane?(pane)
        }
    }
}
