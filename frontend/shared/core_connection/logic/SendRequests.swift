import Foundation

/// Sends requests, and gives each answer to whoever asked.
extension CoreClient {
    /// Sends a request and waits for its answer. Throws `CoreError`, or `CancellationError` if the task is cancelled.
    public func send<R: CoreRequest>(_ request: R) async throws -> R.Response {
        try await send(request, timeout: R.timeout)
    }

    public func send<R: CoreRequest>(_ request: R, timeout: TimeInterval) async throws -> R.Response {
        let id = newID()
        let line = try Self.encode(id: id, request)
        let answer: Data = try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                submit(id, Pending(line: line, deadline: Date() + timeout, method: R.method) { continuation.resume(with: $0) })
                if Task.isCancelled { settle(id, .failure(CancellationError())) }
            }
        } onCancel: {
            settle(id, .failure(CancellationError()))
        }
        let response = try Self.decode(R.self, answer)
        remember(request, response)
        return response
    }

    /// Sends a request without waiting. Calls are delivered in order. Dropped while no core is running.
    public func post<R: CoreRequest>(_ request: R) {
        locked {
            guard state == .running, let connection else { return }
            lastID += 1
            guard let line = try? Self.encode(id: lastID, request) else { return }
            connection.write(line)
        }
    }

    private func newID() -> Int { locked { lastID += 1; return lastID } }

    private func submit(_ id: Int, _ item: Pending) {
        locked {
            switch state {
            case .stopped:
                item.finish(.failure(CoreError(.stopped, "monolith-core isn’t running.")))
                return
            case .running:
                pending[id] = item
                connection?.write(item.line)
            case .starting, .waitingToRestart:
                guard crashes < Self.patience else {
                    item.finish(.failure(CoreError(.stopped, "monolith-core keeps stopping, so this can’t be done now.")))
                    return
                }
                pending[id] = item
                backlog.append(id)
            }
            scheduleSweep()
        }
    }

    func settle(_ id: Int, _ result: Result<Data, Error>) {
        let item = locked { pending.removeValue(forKey: id) }
        item?.finish(result)
    }

    /// Looks for late requests, only while some are open.
    func scheduleSweep() { // locked
        guard !sweeping, !pending.isEmpty else { return }
        sweeping = true
        let next = pending.values.map(\.deadline.timeIntervalSinceNow).min() ?? 1
        timers.asyncAfter(deadline: .now() + min(1, max(0.01, next))) { [weak self] in
            self?.locked {
                guard let self else { return }
                self.sweeping = false
                let now = Date()
                for (id, item) in self.pending where item.deadline < now {
                    self.settle(id, .failure(CoreError(.timeout, "monolith-core didn’t answer \(item.method) in time.")))
                }
                self.backlog.removeAll { self.pending[$0] == nil }
                self.scheduleSweep()
            }
        }
    }
}
