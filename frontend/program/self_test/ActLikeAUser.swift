import AppKit
import MonolithKit

/// Clicks, moves the pointer and waits, as a user would.
extension SnapshotRun {
    func pause(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }

    /// Waits until something is so. Not in time counts as wrong.
    func wait(_ what: String, seconds: Double = 8, found: () -> String = { "" }, until isTrue: () -> Bool) async {
        let end = ProcessInfo.processInfo.systemUptime + seconds
        while !isTrue(), ProcessInfo.processInfo.systemUptime < end { await pause(0.02) }
        let isRight = isTrue()
        check(what, isRight, isRight ? "" : "not after \(Int(seconds)) s. " + found())
    }

    /// Runs a small program of macOS and returns what it printed.
    func tool(_ path: String, _ arguments: [String]) async -> String {
        let process = Process(), output = Pipe()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        process.standardOutput = output
        return await withCheckedContinuation { done in
            process.terminationHandler = { _ in
                done.resume(returning: String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self))
            }
            do { try process.run() } catch {
                process.terminationHandler = nil
                done.resume(returning: "")
            }
        }
    }

    /// The views of a kind, without looking inside those.
    func all<V: NSView>(_ type: V.Type, in view: NSView) -> [V] {
        if let found = view as? V { return [found] }
        return view.subviews.flatMap { all(type, in: $0) }
    }

    /// A click in the middle of what can be seen of a view, through the event queue.
    func click(_ view: NSView) {
        let area = view.visibleRect
        click(view, at: NSPoint(x: area.midX, y: area.midY))
    }

    func doubleClick(_ view: NSView) {
        let area = view.visibleRect
        for count in 1...2 { click(view, at: NSPoint(x: area.midX, y: area.midY), count: count) }
    }

    func click(_ view: NSView, at place: NSPoint, count: Int = 1, holding keys: NSEvent.ModifierFlags = []) {
        guard let window = view.window else { return }
        let point = view.convert(place, to: nil)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            guard let event = NSEvent.mouseEvent(
                with: type, location: point, modifierFlags: keys, timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: count, pressure: 1) else { continue }
            NSApplication.shared.postEvent(event, atStart: false)
        }
    }

    func pointer(_ type: NSEvent.EventType, over view: NSView) -> NSEvent? {
        NSEvent.enterExitEvent(with: type, location: view.convert(NSPoint(x: view.bounds.midX, y: view.bounds.midY), to: nil),
                               modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                               windowNumber: main.windowNumber, context: nil, eventNumber: 0, trackingNumber: 0, userData: nil)
    }
}
