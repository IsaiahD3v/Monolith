import AppKit
import MonolithKit

/// The right pane: the coding agent, or source control or the looks over it.
@MainActor
final class SidePane: NSViewController {
    private let parts: [RightSide.Pane: NSViewController]
    private var shown = RightSide.Pane.agent
    private var motion: Motion?

    init(_ parts: [RightSide.Pane: NSViewController]) {
        self.parts = parts
        super.init(nibName: nil, bundle: nil)
        parts.values.forEach(addChild)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func loadView() {
        view = NSView()
        view.wantsLayer = true
        for pane in RightSide.Pane.allCases {
            guard let part = parts[pane]?.view else { continue }
            part.wantsLayer = true
            part.autoresizingMask = [.width, .height]
            part.isHidden = pane != shown
            view.addSubview(part)
        }
    }

    /// One fades into the other.
    func show(_ wanted: RightSide.Pane, animated: Bool) {
        guard wanted != shown, let new = parts[wanted]?.view, let old = parts[shown]?.view else { return }
        shown = wanted
        motion?.cancel()
        // The one before may still have been on its way.
        for part in parts.values where part.view !== new && part.view !== old { part.view.isHidden = true }
        new.frame = view.bounds
        new.isHidden = false
        let step = { (part: Double) in
            new.alphaValue = part
            old.alphaValue = 1 - part
        }
        let done = { [weak self] in
            self?.motion = nil
            old.isHidden = true
            old.alphaValue = 1
        }
        if animated {
            motion = Motion.run(on: view, step, done: done)
        } else {
            step(1)
            done()
        }
    }
}
