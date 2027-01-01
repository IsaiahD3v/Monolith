import AppKit
import MonolithKit

/// What it costs when a pane slides in or out. At 120 pictures a second there are 8 ms for everything in each.
extension SnapshotRun {
    /// Processor seconds of the whole app so far.
    func cpu() -> Double {
        var used = rusage()
        getrusage(RUSAGE_SELF, &used)
        return Double(used.ru_utime.tv_sec + used.ru_stime.tv_sec) + Double(used.ru_utime.tv_usec + used.ru_stime.tv_usec) / 1_000_000
    }

    func sliding() async {
        Theme.ignoresSystem = true // GitHub's Mac has reduced motion on, and then nothing slides
        defer { Theme.ignoresSystem = false }
        for (name, command) in [("the tree", Command.toggleTree), ("the agent", .toggleAgent), ("the terminal", .toggleTerminal)] {
            var spent = 0.0, pictures = 0, slowest = 0.0
            let counter = NotificationCenter.default.addObserver(forName: NSSplitView.didResizeSubviewsNotification, object: nil, queue: nil) { _ in pictures += 1 }
            // Every turn of the main thread: a long one is a picture that came late.
            var begun = now
            let before = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.afterWaiting.rawValue, true, 0) { _, _ in begun = ProcessInfo.processInfo.systemUptime }
            let after = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.beforeWaiting.rawValue, true, .max) { _, _ in
                slowest = max(slowest, ProcessInfo.processInfo.systemUptime - begun)
            }
            for _ in 0..<2 { // away and back, or the other way around
                let start = cpu()
                controller.perform(command)
                // Opening a shell or the first picture of a pane is not what is measured.
                begun = now
                CFRunLoopAddObserver(CFRunLoopGetMain(), before, .commonModes)
                CFRunLoopAddObserver(CFRunLoopGetMain(), after, .commonModes)
                await pause(0.7)
                CFRunLoopRemoveObserver(CFRunLoopGetMain(), before, .commonModes)
                CFRunLoopRemoveObserver(CFRunLoopGetMain(), after, .commonModes)
                spent += cpu() - start
                await pause(0.3)
            }
            NotificationCenter.default.removeObserver(counter)
            row("Sliding \(name) in and out: processor time, steps, slowest turn", "\(ms(spent)), \(pictures), \(ms(slowest))", "8 ms a turn")
        }
    }
}
