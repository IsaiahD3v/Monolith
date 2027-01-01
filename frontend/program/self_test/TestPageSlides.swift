import AppKit
import MonolithKit

/// The page while a pane beside it slides: it goes along with the pane and never jumps.
extension SnapshotRun {
    func pageSlides() async {
        guard let pane = editor.pane, let paper = pane.sheetView.subviews.first else { return check("there is a page to slide", false) }
        let clip = pane.scrollView.contentView
        func page() -> NSRect { paper.convert(paper.bounds, to: nil) }
        for (name, command) in [("the agent", Command.toggleAgent), ("the tree", .toggleTree)] {
            for way in ["out", "in"] {
                let before = page()
                controller.perform(command)
                main.layoutIfNeeded()
                let first = page()
                var steps = 0, off: [String] = [], last = first
                let end = ProcessInfo.processInfo.systemUptime + 0.7
                while ProcessInfo.processInfo.systemUptime < end {
                    main.layoutIfNeeded()
                    let now = page(), room = clip.convert(clip.bounds, to: nil)
                    if now != last { steps += 1 }
                    last = now
                    let text = pane.textView.convert(pane.textView.bounds, to: nil).insetBy(dx: Sheet.gap, dy: 0)
                    let isRight = abs(now.midX - room.midX) <= 1.5 && now.width <= room.width - 2 * Sheet.gap + 1.5 && text.maxX <= now.maxX + 1.5 && abs(text.minX - now.minX) <= 1
                    if !isRight { off.append("page \(now.minX) to \(now.maxX), text \(text.minX) to \(text.maxX), room \(room.minX) to \(room.maxX)") }
                    if steps == 3, way == "in", let image = image(of: main) {
                        try? image.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: folder + "/drawn/sliding-\(command).png"))
                        steps += 1
                    }
                    await pause(0.004)
                }
                // One step of the pane may be over already, which is an eighth of its way at 120 a second and a quarter at 60.
                let jump = max(abs(first.minX - before.minX), abs(first.width - before.width))
                check("the page doesn't jump when \(name) slides \(way)", jump <= 90, "from \(before) to \(first)")
                check("and goes along with it", off.isEmpty && steps >= 3, "\(steps) steps, \(off.count) wrong: \(off.prefix(2))")
                check("its lines fill it at the end", abs(pane.textView.frame.width - 2 * Sheet.gap - last.width) <= 1, "\(pane.textView.frame.width), \(last.width)")
            }
        }
    }

    /// The terminal covers the code and uncovers it. The text keeps its size until the end, so it is drawn once.
    /// Comes after the tests that count terminals, because it opens one.
    func terminalSlides() async {
        await openFile("app/orders.py")
        guard let pane = editor.pane, let paper = pane.sheetView.subviews.first else { return check("there is a page for the terminal to cover", false) }
        if isTerminalVisible {
            controller.perform(.toggleTerminal)
            await pause(0.7)
        }
        let text = pane.textView
        func page() -> NSRect { paper.convert(paper.bounds, to: nil) }
        func top() -> CGFloat { text.convert(text.visibleRect, to: nil).maxY }
        for way in ["out", "in"] {
            let before = top()
            controller.perform(.toggleTerminal)
            var heights = Set<CGFloat>(), sizes = Set<CGFloat>(), off: [String] = []
            let end = ProcessInfo.processInfo.systemUptime + 0.7
            while ProcessInfo.processInfo.systemUptime < end {
                main.layoutIfNeeded()
                let room = pane.convert(pane.bounds, to: nil), now = page()
                if heights.insert(room.height).inserted, heights.count == 4, let image = image(of: main) {
                    try? image.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: folder + "/drawn/sliding-terminal-\(way).png"))
                }
                sizes.insert(pane.scrollView.frame.height)
                // Of a long page only a little more than what shows is kept.
                let isLong = text.frame.height > pane.scrollView.contentView.bounds.height + 1
                if abs(top() - before) > 1 || !isLong && now.minY < room.minY { off.append("top \(top()), page \(now), room \(room)") }
                await pause(0.004)
            }
            check("the code stays where it is when the terminal slides \(way)", off.isEmpty && heights.count >= 3, "\(heights.count) steps, \(off.count) wrong: \(off.prefix(2))")
            check("and is not made anew for every step", sizes.count <= 2, "\(sizes)")
            check("and has all its room at the end", pane.heldHeight == nil && abs(pane.scrollView.frame.height - pane.bounds.height) < 1, "\(pane.scrollView.frame), \(pane.bounds)")
        }
    }
}
