import AppKit
import MonolithKit

/// Opens the menu under the path, and closes it once the pointer is gone.
extension PathControl: NSPopoverDelegate {
    func openMenu() {
        wait?.cancel()
        guard let path, !popover.isShown, window != nil else { return }
        let menu = PathMenu(path: path)
        menu.onCommand = { [weak self] command in
            self?.closeMenu()
            self?.onCommand?(command)
        }
        menu.onPointer = { [weak self] inside in
            self?.isPointerInMenu = inside
            if !inside { self?.closeSoon() }
        }
        isPointerInMenu = false
        popover.contentViewController = menu
        popover.contentSize = menu.view.fittingSize
        popover.show(relativeTo: bounds, of: self, preferredEdge: .minY)
        menu.view.window?.fadeIn()
        growOrShrink()
    }

    /// Leaves time to cross the gap between the path and the menu.
    func closeSoon() {
        wait?.cancel()
        wait = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard !Task.isCancelled, let self, !self.isPointerHere, !self.isPointerInMenu else { return }
            self.closeMenu()
        }
    }

    /// However it was closed, by the pointer, a click elsewhere or Escape.
    func popoverDidClose(_ notification: Notification) { growOrShrink() }

    func closeMenu() {
        wait?.cancel()
        guard popover.isShown, !isClosing else { return growOrShrink() }
        guard let window = popover.contentViewController?.view.window else { return popover.close() }
        isClosing = true
        window.fadeOut { [weak self] in
            self?.isClosing = false
            self?.popover.close()
        }
    }
}
