import AppKit
import MonolithKit

/// Gives new output to its terminal as soon as it is there. The terminal draws it.
extension TerminalHub {
    func feedSoon(_ session: TerminalSession) {
        if !waiting.contains(where: { $0 === session }) { waiting.append(session) }
        schedule(isSeen: Attention.shared.level != .away)
    }

    /// Monolith can be seen again: what was gathered is shown at once.
    func catchUp() {
        if !waiting.isEmpty { feed() }
    }

    private func schedule(isSeen: Bool) {
        guard let delay = pacer.request(now: ProcessInfo.processInfo.systemUptime, isSeen: isSeen) else { return }
        if delay == 0 {
            feed()
        } else {
            // An ordinary timer may come several refreshes late.
            let timer = DispatchSource.makeTimerSource(flags: isSeen ? .strict : [], queue: .main)
            timer.setEventHandler { [weak self] in
                timer.cancel()
                MainActor.assumeIsolated { self?.feed() }
            }
            timer.schedule(deadline: .now() + delay, leeway: .milliseconds(isSeen ? 1 : 100))
            timer.resume()
        }
    }

    private func feed() {
        let start = ProcessInfo.processInfo.systemUptime
        let stop = start + pacer.left(now: start)
        while !waiting.isEmpty, ProcessInfo.processInfo.systemUptime < stop {
            let session = waiting.removeFirst()
            if session.feed(), !session.isClosed { waiting.append(session) }
        }
        pacer.fed(from: start, to: ProcessInfo.processInfo.systemUptime)
        if !waiting.isEmpty { schedule(isSeen: true) } // the program may be waiting for room
    }
}
