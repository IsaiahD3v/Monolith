import AppKit
import MonolithKit
import SwiftUI

/// Source control as the rest of the app sees it. It is shown in a window of its own, or in the pane on the right,
/// and only while it is seen does it ask Git anything.
@MainActor
final class SourceControl {
    var onOpenFolder: (() -> Void)? { didSet { store.onOpenFolder = onOpenFolder } }
    var onOpenFile: ((String) -> Void)? { didSet { store.onOpenFile = onOpenFile } }
    /// Git works with what is on the disk, so everything is saved first.
    var onSave: (() async throws -> Void)? { didSet { store.onSave = onSave } }
    /// A folder from GitHub is open. Source control stays on show.
    var onDownloaded: (() -> Void)? { didSet { store.onDownloaded = onDownloaded } }
    /// From the window to the pane, or back.
    var onMove: ((_ toPane: Bool) -> Void)?

    /// Its window opened or closed.
    var onWindow: (() -> Void)?

    let store: SourceStore
    private let model: AppModel
    private var window: NSPanel?
    private var closing: NSObjectProtocol?
    private let watch = GitWatch()
    private var waiting: Task<Void, Never>?

    init(model: AppModel) {
        self.model = model
        store = SourceStore(model: model)
        model.onRootChange { [weak self] _ in
            self?.store.forget()
            self?.refreshSoon()
        }
        model.onEvent(FsChanged.self) { [weak self] _ in self?.refreshSoon() }
        model.onEvent(CoreRestarted.self) { [weak self] _ in self?.refreshSoon() }
        watch.onChange = { [weak self] in self?.refreshSoon() }
        store.onRepository = { [weak self] root in self?.watch.look(at: self?.store.isSeen == true ? root : nil) }
    }

    /// Something changed. Shown now, or once the user touches Monolith again.
    func refreshSoon() {
        guard store.isSeen else { return }
        if Attention.shared.level == .using { return lookSoon() }
        Attention.shared.wait("source control") { [weak self] in // the changes are over, so there is nothing to wait for
            guard let self, store.isSeen else { return }
            Task { await self.store.refresh() }
        }
    }

    /// Many files often change at once. They are looked at once.
    private func lookSoon() {
        guard store.isSeen, waiting == nil else { return }
        waiting = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 300_000_000)
            self?.waiting = nil
            await self?.store.refresh()
        }
    }

    /// The pane or the window came on screen, or left it.
    func seen(_ isSeen: Bool, isWide: Bool) {
        guard store.isSeen != isSeen || store.isWide != isWide else { return }
        store.isSeen = isSeen
        store.isWide = isWide
        if isSeen {
            store.gitHub.look()
            Task { await store.refresh() }
        } else {
            watch.look(at: nil)
            store.rest()
        }
    }

    // MARK: The window

    var isWindowOpen: Bool { window?.isVisible == true }
    var windowForPictures: NSWindow? { window }

    func openOrCloseWindow() {
        if isWindowOpen, window?.isKeyWindow == true { closeWindow() } else { openWindow() }
    }

    func openWindow() {
        if let window, window.isVisible { return window.makeKeyAndOrderFront(nil) }
        let size = NSSize(width: 920, height: 600)
        let panel = SourceWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.titled, .closable, .resizable, .miniaturizable],
                                 backing: .buffered, defer: true)
        panel.title = "Source Control"
        panel.titlebarAppearsTransparent = true
        panel.backgroundColor = Theme.paneBackground
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.isRestorable = false
        panel.contentMinSize = NSSize(width: 700, height: 420)
        let content = NSHostingView(rootView: SourceView(store: store, isWide: true) { [weak self] in self?.onMove?(true) })
        content.sizingOptions = []
        panel.contentView = content
        panel.setContentSize(size)
        panel.center()
        _ = panel.setFrameAutosaveName("Source Control")
        window = panel
        seen(true, isWide: true)
        closing = NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: panel, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.windowClosed() }
        }
        panel.makeKeyAndOrderFront(nil)
        panel.fadeIn()
        onWindow?()
    }

    func closeWindow() { window?.close() }

    private func windowClosed() {
        if let closing { NotificationCenter.default.removeObserver(closing) }
        closing = nil
        window = nil
        seen(false, isWide: true)
        onWindow?()
    }
}

/// Esc closes it, as it does any pop-up.
private final class SourceWindow: NSPanel {
    override var canBecomeMain: Bool { false }
    override func cancelOperation(_ sender: Any?) { close() }
}
