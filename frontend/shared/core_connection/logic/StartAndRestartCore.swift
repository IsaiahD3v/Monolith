import Foundation
#if canImport(Darwin)
import Darwin
#else
import Glibc
#endif

/// Starts the core, starts it again after a crash, and stops it.
extension CoreClient {
    public func start() {
        locked { if state == .stopped { launch() } }
    }

    /// Asks the core to exit, which also ends its terminals, and makes sure that it does. Doesn't restart it.
    public func shutdown(grace: TimeInterval = 2) async {
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            timers.async { self.stop(grace: grace); done.resume() }
        }
    }

    /// The same for the moment the app quits, when nothing can wait for a task.
    public func shutdownNow(grace: TimeInterval = 2) { stop(grace: grace) }

    private func launch() { // locked
        setState(.starting)
        let connection = Connection(executable: executable, arguments: arguments)
        connection.onLine = { [weak self, weak connection] line in
            if let self, let connection { self.received(line, on: connection) }
        }
        connection.onEnd = { [weak self, weak connection] in
            if let self, let connection { self.ended(connection) }
        }
        self.connection = connection
        do {
            try connection.start()
        } catch {
            crashed(CoreError(.stopped, "monolith-core can’t be started: \(error.localizedDescription)"))
            return
        }
        var first: [(Int, Data, String)] = []
        func add<R: CoreRequest>(_ request: R) {
            lastID += 1
            if let line = try? Self.encode(id: lastID, request) { first.append((lastID, line, R.method)) }
        }
        add(CoreHello())
        if let root { add(WorkspaceOpen(path: root)) }
        for path in readFiles.sorted() where !Paths.isInside(path, root) { add(FileRead(path: path, Reading(boxes: true))) }
        handshake = Set(first.map { $0.0 })
        let hello = first[0].0
        for (id, line, method) in first {
            pending[id] = Pending(line: line, deadline: Date() + 10, method: method) { [weak self] result in
                self?.shook(id, isHello: id == hello, result)
            }
            connection.write(line)
        }
        scheduleSweep()
    }

    private func shook(_ id: Int, isHello: Bool, _ result: Result<Data, Error>) {
        locked {
            guard handshake.remove(id) != nil, state == .starting else { return }
            if isHello {
                let hello = result.flatMap { line in Result { try Self.decode(CoreHello.self, line) } }
                guard case .success(let answer) = hello, answer.protocol == MonolithKit.protocolVersion else {
                    connection?.kill() // not a core we can talk to; ended() deals with the rest
                    return
                }
            }
            guard handshake.isEmpty else { return }
            let again = everRan
            everRan = true
            setState(.running)
            runningSince = Date()
            for id in backlog { if let item = pending[id] { connection?.write(item.line) } }
            backlog = []
            if again { emit(CoreRestarted.name, line: Data(#"{"params":{}}"#.utf8)) }
        }
    }

    private func ended(_ ended: Connection) {
        locked {
            guard ended === connection else { return }
            let wasRunning = state == .running
            crashed(CoreError(.stopped, "monolith-core stopped. It is being started again."))
            if wasRunning { emit(CoreLost.name, line: Data(#"{"params":{}}"#.utf8)) }
        }
    }

    private func crashed(_ error: CoreError) { // locked
        connection = nil
        if state == .running, let runningSince, Date().timeIntervalSince(runningSince) > 30 { crashes = 0 }
        crashes += 1
        handshake = []
        setState(.waitingToRestart)
        let waiting = Set(backlog)
        for id in pending.keys.sorted() where crashes >= Self.patience || !waiting.contains(id) {
            settle(id, .failure(error))
        }
        backlog = backlog.filter { pending[$0] != nil }
        let delay = restartDelays[min(crashes - 1, restartDelays.count - 1)]
        timers.asyncAfter(deadline: .now() + delay) { [weak self] in
            self?.locked { if let self, self.state == .waitingToRestart { self.launch() } }
        }
    }

    private func stop(grace: TimeInterval) {
        let old: Connection? = locked {
            let old = connection
            connection = nil
            setState(.stopped)
            backlog = []
            handshake = []
            for id in pending.keys.sorted() { settle(id, .failure(CoreError(.stopped, "Monolith is closing."))) }
            if let old {
                lastID += 1
                if let line = try? Self.encode(id: lastID, CoreShutdown()) { old.write(line) }
                old.closeInput()
            }
            return old
        }
        guard let old else { return }
        if !old.waitForExit(grace) {
            old.process.terminate()
            if !old.waitForExit(0.5) { old.kill() }
        }
    }

    /// What a new core has to be told after a crash.
    func remember<R: CoreRequest>(_ request: R, _ response: R.Response) {
        locked {
            switch (request, response) {
            case (is WorkspaceOpen, let answer as WorkspaceOpen.Response): root = answer.root
            case (is WorkspaceClose, _): root = nil
            case (let read as FileRead, _): readFiles.insert(read.path)
            default: break
            }
        }
    }
}
