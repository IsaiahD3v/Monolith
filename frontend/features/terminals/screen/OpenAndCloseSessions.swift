import AppKit
import MonolithKit

/// Opens terminals in the core, and closes them.
extension TerminalHub {
    func makeSession(_ kind: TermKind) -> TerminalSession {
        TerminalSession(kind: kind, client: model.client)
    }

    /// Opens a terminal for the session, at the size its view has. Returns the title.
    /// If the session was closed in the meantime, the terminal is closed again.
    func open(_ session: TerminalSession, cwd: String?, command: [String]? = nil, title: String? = nil) async throws -> String {
        let size = session.gridSize
        let losses = self.losses
        let answer = try await model.client.send(TermOpen(
            cwd: cwd, cols: size.cols, rows: size.rows, command: command, title: title, kind: session.kind))
        guard losses == self.losses else { // the core that opened it is gone already
            session.lost()
            return answer.title
        }
        session.pid = Int32(exactly: answer.pid)
        attach(session, to: answer.termID, size: size)
        return answer.title
    }

    /// Joins a session and a terminal of the core, with all that has come from it so far.
    func attach(_ session: TerminalSession, to termID: String, size: (cols: Int, rows: Int)? = nil) {
        guard session.isRunning, !session.isClosed else {
            forget(termID)
            return
        }
        sessions[termID] = session
        session.attach(termID, size: size)
        guard let before = early.removeValue(forKey: termID) else { return }
        for data in before.data { session.receive(data) }
        if let end = before.end { session.ended(end) }
        feedSoon(session)
    }

    func close(_ session: TerminalSession) {
        FreeMemory.soon()
        session.isClosed = true
        waiting.removeAll { $0 === session }
        if let termID = session.termID { forget(termID) }
    }

    private func forget(_ termID: String) {
        sessions[termID] = nil
        early[termID] = nil
        closed.insert(termID)
        model.client.post(TermClose(termID: termID))
    }
}
