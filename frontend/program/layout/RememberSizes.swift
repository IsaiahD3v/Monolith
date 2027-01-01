import AppKit
import MonolithKit

/// How large each pane is, and remembering it after a drag.
extension SplitLayout {
    static func least(_ part: Part) -> CGFloat {
        switch part {
        case .tree: 170
        case .terminal: 100
        case .side: 240
        }
    }

    func size(_ part: Part) -> CGFloat {
        let size = item(part).viewController.view.frame.size
        return part == .terminal ? size.height : size.width
    }

    /// The size a part has when it is open.
    func wanted(_ part: Part) -> CGFloat {
        let size: CGFloat
        switch part {
        case .tree: size = CGFloat(settings.treeWidth)
        case .terminal: size = settings.terminalHeight.map { CGFloat($0) } ?? centre.splitView.bounds.height / 3
        case .side: size = CGFloat(settings.agentWidth)
        }
        return max(size, Self.least(part))
    }

    @objc func resized(_ notification: Notification) {
        guard !isBusy, motions.isEmpty else { return }
        for part in Part.allCases {
            let visible = !item(part).isCollapsed
            if visible, open.contains(part) { remember(part) }
            guard open.contains(part) != visible else { continue }
            if visible { open.insert(part) } else { open.remove(part) }
            switch part {
            case .tree: onDragged?(.tree, visible)
            case .terminal: onDragged?(.terminal, visible)
            case .side:
                if visible { side.open() } else { side.close() }
                if let shown = side.shown { sidePane.show(shown, animated: false) }
                onDragged?(.agent, visible)
            }
        }
    }

    private func remember(_ part: Part) {
        let size = Double(size(part))
        guard size >= Double(Self.least(part)) else { return }
        switch part {
        case .tree: if settings.treeWidth != size { settings.treeWidth = size }
        case .terminal: if settings.terminalHeight != size { settings.terminalHeight = size }
        case .side: if settings.agentWidth != size { settings.agentWidth = size }
        }
    }
}
