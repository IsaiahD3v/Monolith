import AppKit
import MonolithKit
import SwiftUI

/// The pop-up under Run: the language of the current file isn't installed, and Monolith can get it.
@MainActor
final class InstallPopover {
    private var popover: NSPopover?
    var isShown: Bool { popover?.isShown == true }

    func show(_ offer: InstallOffer, under button: NSView, install: @escaping () -> Void, notNow: @escaping () -> Void) {
        close()
        guard button.window != nil else { return }
        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = false
        let view = InstallView(offer: offer, install: { [weak self] in
            self?.close()
            install()
        }, notNow: { [weak self] in
            self?.close()
            notNow()
        })
        let content = NSHostingController(rootView: view)
        content.sizingOptions = .preferredContentSize
        popover.contentViewController = content
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        content.view.window?.fadeIn()
        self.popover = popover
    }

    func close() {
        guard let popover, popover.isShown else { return self.popover = nil }
        self.popover = nil
        guard let window = popover.contentViewController?.view.window else { return popover.close() }
        window.fadeOut { popover.close() }
    }
}
