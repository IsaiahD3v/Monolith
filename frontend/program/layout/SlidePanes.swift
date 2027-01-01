import AppKit
import MonolithKit

/// Slides a pane in or out.
extension SplitLayout {
    /// Slides a part in or out, from where it is now.
    func slide(_ part: Part, _ visible: Bool) {
        guard open.contains(part) != visible else { return }
        if visible { open.insert(part) } else { open.remove(part) }
        motions.removeValue(forKey: part)?.cancel()
        let wasBusy = isBusy
        isBusy = true
        let item = item(part), pane = panes[part]!
        let split = part == .terminal ? centre.splitView : splitView
        split.layoutSubtreeIfNeeded()

        guard isStarted, !Motion.isReduced else {
            item.isCollapsed = !visible
            split.layoutSubtreeIfNeeded()
            if visible { place(part, wanted(part)) }
            isBusy = wasBusy
            return
        }
        // Another part may leave less room than the size that is remembered.
        let start = item.isCollapsed ? 1 : size(part)
        let room = (part == .terminal ? split.bounds.height - 120 : split.bounds.width - 340) - split.dividerThickness
        let full = visible ? min(wanted(part), max(room - others(part), Self.least(part))).rounded() : max(pane.held ?? size(part), Self.least(part))
        pane.hold(full)
        if part == .terminal { onTerminalSlide?(visible ? 0 : start + split.dividerThickness) }
        item.canCollapse = false // or macOS would fold it as soon as it is small
        item.minimumThickness = 0
        if item.isCollapsed {
            item.isCollapsed = false
            // macOS 27 gives the pane its least size at once, but the code its new one only later. What comes next needs both.
            place(part, start)
            split.layoutSubtreeIfNeeded()
        }
        let end = visible ? full : 1, pixels = Double(view.window?.backingScaleFactor ?? 2)
        ends[part] = visible ? full : 0
        if part != .terminal { onSlide?(widthToCome) }
        let motion = Motion.run(on: splitView, { [weak self] step in
            self?.place(part, CGFloat(EaseOut.place(step, from: Double(start), to: Double(end), pixelsPerPoint: pixels)))
        }, done: { [weak self] in
            guard let self else { return }
            motions[part] = nil
            ends[part] = nil
            item.canCollapse = true
            item.isCollapsed = !visible
            item.minimumThickness = Self.least(part)
            pane.hold(nil)
            if visible { place(part, full) }
            split.layoutSubtreeIfNeeded()
            isBusy = !motions.isEmpty
            FreeMemory.soon()
            if part == .terminal { onTerminalSlide?(nil) }
            if part != .terminal, ends[.tree] == nil, ends[.side] == nil { onSlide?(nil) }
        })
        if let motion { motions[part] = motion }
    }

    /// How much wider the code will be when everything has arrived.
    private var widthToCome: CGFloat {
        var change: CGFloat = 0
        for part in [Part.tree, .side] {
            guard let end = ends[part] else { continue }
            change += size(part) - end
            if end == 0 { change += splitView.dividerThickness }
        }
        return change
    }

    /// The width that the other side needs.
    private func others(_ part: Part) -> CGFloat {
        switch part {
        case .tree: open.contains(.side) ? size(.side) + splitView.dividerThickness : 0
        case .side: open.contains(.tree) ? size(.tree) + splitView.dividerThickness : 0
        case .terminal: 0
        }
    }

    private func place(_ part: Part, _ size: CGFloat) {
        switch part {
        case .tree: splitView.setPosition(size, ofDividerAt: 0)
        case .terminal:
            let split = centre.splitView
            split.setPosition(split.bounds.height - split.dividerThickness - size, ofDividerAt: 0)
        case .side: splitView.setPosition(splitView.bounds.width - splitView.dividerThickness - size, ofDividerAt: 1)
        }
    }
}
