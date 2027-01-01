import AppKit
import MonolithKit

/// Holding Space over a file in the tree shows what is in it, and letting go takes it away.
///
/// The keyboard usually belongs to the code, so Space is only taken if the pointer came to the tree after the last
/// key was typed. Even then a short press still types a space: only holding it down is a look.
@MainActor
final class HoldToLook {
    private let tree: FileTreeViewController
    private let window = LookWindow()
    private var keys: Any?
    private var moves: PointerWatch?

    private var lastKey = 0.0
    private var lastMove = 0.0
    private var isHeld = false
    /// A Space for somebody else, until it is clear whether it is held.
    private var waiting: NSEvent?
    private static let hold = 0.22

    init(_ tree: FileTreeViewController) {
        self.tree = tree
        keys = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] event in
            guard let self else { return event }
            return event.type == .keyDown ? pressed(event) : released(event)
        }
    }

    /// The pointer came to the tree after the last key.
    var hasPointer: Bool { lastMove > lastKey }
    var isShown: Bool { window.isVisible }
    var shownPath: String? { window.path }

    /// Once the tree is on screen.
    func start() {
        moves = PointerWatch(tree.scroll) { [weak self] in
            guard let self else { return }
            lastMove = ProcessInfo.processInfo.systemUptime
            if isHeld { look() }
        }
        NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification, object: tree.view.window, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.letGo() }
        }
    }

    private func pressed(_ event: NSEvent) -> NSEvent? {
        let isSpace = event.keyCode == 49 && event.modifierFlags.intersection([.command, .option, .control, .shift]).isEmpty
        guard isSpace else {
            handOn()
            lastKey = event.timestamp
            return event
        }
        if isHeld || waiting != nil { return nil } // it repeats while it is held
        let hasFocus = event.window?.firstResponder === tree.outline
        guard !event.isARepeat, event.window != nil, event.window === tree.view.window, tree.typing == nil, file(hasFocus) != nil,
              hasFocus || hasPointer else {
            lastKey = event.timestamp
            return event
        }
        if hasFocus {
            isHeld = true
            look()
        } else {
            waiting = event
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.hold) { [weak self] in
                MainActor.assumeIsolated {
                    guard let self, self.waiting === event else { return }
                    self.waiting = nil
                    self.isHeld = true
                    self.look()
                }
            }
        }
        return nil
    }

    private func released(_ event: NSEvent) -> NSEvent? {
        guard event.keyCode == 49 else { return event }
        if isHeld {
            letGo()
            return nil
        }
        handOn()
        return event
    }

    /// It was only a space. It goes where it belongs, before whatever was typed next.
    private func handOn() {
        guard let event = waiting else { return }
        waiting = nil
        lastKey = event.timestamp
        event.window?.sendEvent(event)
    }

    private func letGo() {
        isHeld = false
        window.close()
    }

    private func look() {
        guard let (node, row) = file(tree.view.window?.firstResponder === tree.outline), let main = tree.view.window else { return }
        let edge = tree.scroll.convert(tree.scroll.bounds, to: nil).maxX
        let middle = tree.outline.convert(tree.outline.rect(ofRow: row), to: nil).midY
        window.show(node.path, beside: main.convertPoint(toScreen: NSPoint(x: edge + 8, y: middle)), in: main, tree.model.settings)
    }

    /// The file under the pointer. Beside the rows: the selected one, if the tree has the focus.
    private func file(_ hasFocus: Bool) -> (TreeNode, Int)? {
        guard let main = tree.view.window else { return nil }
        let point = tree.outline.convert(main.mouseLocationOutsideOfEventStream, from: nil)
        let isOver = tree.outline.visibleRect.contains(point)
        let row = isOver ? tree.outline.row(at: point) : hasFocus ? tree.outline.selectedRow : -1
        guard row >= 0, let node = tree.outline.item(atRow: row) as? TreeNode, node.kind == .file else { return nil }
        return (node, row)
    }
}

/// Says when the pointer moves over a view.
private final class PointerWatch: NSObject {
    private let moved: () -> Void

    @MainActor
    init(_ view: NSView, _ moved: @escaping () -> Void) {
        self.moved = moved
        super.init()
        view.addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect], owner: self, userInfo: nil))
    }

    // The name that macOS calls. Without it, Swift makes another one in a class that isn't a view.
    @objc(mouseMoved:) func mouseMoved(with event: NSEvent) { moved() }
}
