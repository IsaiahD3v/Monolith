import AppKit
import MonolithKit

/// Brings each piece of output to its terminal.
extension TerminalHub {
    func received(_ event: TermData) {
        if let session = sessions[event.termID] {
            session.receive(event.data)
            feedSoon(session)
        } else if !closed.contains(event.termID) {
            early[event.termID, default: Early()].data.append(event.data)
        }
    }

    func exited(_ event: TermExit) {
        let end: TerminalEnd = event.signal.map { .signal($0) } ?? .code(event.code ?? 0)
        if let session = sessions[event.termID] {
            session.ended(end)
        } else if !closed.contains(event.termID) {
            early[event.termID, default: Early()].end = end
        }
    }

    /// A new core counts its terminals from the start again, so nothing of the old one may stay.
    func coreLost() {
        losses += 1
        let all = Array(sessions.values)
        sessions = [:]
        early = [:]
        closed = []
        for session in all { session.lost() }
    }
}
