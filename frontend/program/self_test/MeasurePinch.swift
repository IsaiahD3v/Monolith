import AppKit
import MonolithKit

/// How long each step of a pinch takes. At 120 pictures a second there are 8 ms for everything.
extension SnapshotRun {
    func pinching() async {
        guard let pane = editor.pane else { return check("there is code to pinch", false) }
        let middle = pane.convert(NSPoint(x: pane.bounds.midX, y: pane.bounds.midY), to: nil)
        func timed(_ work: () -> Void) -> Double {
            let start = now
            work()
            show()
            return now - start
        }
        func middle3(_ times: [Double]) -> String { [0.5, 0.95, 1].map { ms(times.sorted()[min(times.count - 1, Int(Double(times.count) * $0))]) }.joined(separator: ", ") }

        var old: [Double] = [], new: [Double] = []
        let steps = (0..<90).map { sin(Double($0) / 90 * 2 * .pi) * 0.04 }
        for step in steps {
            old.append(timed { pane.scrollView.magnification *= 1 + step })
            await pause(0.008)
        }
        pane.scrollView.magnification = 1
        await pause(0.3)
        let start = timed { pane.startPinch(at: middle) }
        for step in steps {
            new.append(timed { pane.changePinch(by: step) })
            await pause(0.008)
        }
        let end = timed { pane.endPinch() }
        controller.perform(.normalText)
        row("A step of a pinch, 90 steps: middle, 95th, slowest", middle3(new), "8 ms")
        row("The same when macOS draws every step anew", middle3(old))
        row("Beginning and ending a pinch", "\(ms(start)), \(ms(end))", "50 ms")
    }
}
