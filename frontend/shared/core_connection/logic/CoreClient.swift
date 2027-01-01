import Foundation

/// Starts monolith-core and talks to it, one JSON object per line.
///
/// - `send` waits for the answer. `post` doesn't, and keeps the order of the calls: use it for
///   terminal input, resizes and acknowledgements.
/// - Reading and writing have a thread each, so a full pipe in one direction never blocks the other.
/// - After a crash every waiting request fails with `CoreError.stopped`, `CoreLost` is sent, and a new
///   core is started. It gets the open folder and the loose files again before anything else, then
///   `CoreRestarted` is sent. Requests made in between wait for it.
public final class CoreClient: @unchecked Sendable {
    public enum State: Equatable, Sendable { case stopped, starting, running, waitingToRestart }
    static let maxLine = 32 * 1024 * 1024
    let executable: URL
    let arguments: [String]
    let restartDelays: [TimeInterval]

    /// Crashes in a row after which requests fail at once instead of waiting for the next start.
    static let patience = 3

    private let lock = NSRecursiveLock()
    let timers = DispatchQueue(label: "monolith.core.timers", qos: .utility)

    // Everything below is guarded by `lock`.
    var state = State.stopped

    var connection: Connection?
    var pending: [Int: Pending] = [:]
    var backlog: [Int] = []          // ids that wait for the handshake
    var handshake: Set<Int> = []     // ids of hello and the replay
    var lastID = 0
    var crashes = 0
    var everRan = false
    var runningSince: Date?
    var sweeping = false
    var handlers: [String: [(Data) -> Void]] = [:]
    private var stateHandlers: [(State) -> Void] = []
    var root: String?
    var readFiles: Set<String> = []
    private var reads = Reading()

    /// How files that aren't UTF-8 are read.
    public var reading: Reading {
        get { locked { reads } }
        set { locked { reads = newValue } }
    }

    struct Pending {
        let line: Data
        let deadline: Date
        let method: String
        let finish: (Result<Data, Error>) -> Void
    }

    public init(executable: URL, arguments: [String] = [], restartDelays: [TimeInterval] = [0.2, 1, 3, 10]) {
        self.executable = executable
        self.arguments = arguments
        self.restartDelays = restartDelays
    }

    public var currentState: State { locked { state } }

    /// The core's process id, while it runs.
    public var processID: Int32? { locked { connection?.process.processIdentifier } }

    /// Crashes since the core last ran for a while. From 3 on, requests fail at once.
    public var crashesInARow: Int { locked { crashes } }

    /// Called on any thread. Don't wait for another thread in it.
    public func onStateChange(_ handler: @escaping @Sendable (State) -> Void) {
        locked { stateHandlers.append(handler) }
    }

    /// `handler` is called on the reader thread, in the order the core sent the events. Keep it short.
    /// In the app use `AppModel.onEvent`, which calls on the main thread.
    public func onEvent<E: CoreEvent>(_ type: E.Type, _ handler: @escaping @Sendable (E) -> Void) {
        locked {
            handlers[E.name, default: []].append { line in
                if let event = try? JSONDecoder().decode(EventLine<E>.self, from: line) { handler(event.params) }
            }
        }
    }

    func setState(_ new: State) { // locked
        guard new != state else { return }
        state = new
        for handler in stateHandlers { handler(new) }
    }

    func locked<T>(_ body: () throws -> T) rethrows -> T {
        lock.lock()
        defer { lock.unlock() }
        return try body()
    }
}
