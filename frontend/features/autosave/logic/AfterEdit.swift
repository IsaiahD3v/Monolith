import Foundation

/// Does something a while after the first edit, and then rests until the next one. Autosave and the journal
/// use it. There is no clock that ticks: while nobody types, nothing runs.
@MainActor
public final class AfterEdit {
    /// How long to wait. Zero: never. What is waiting starts over.
    public var delay: Duration {
        didSet {
            guard delay != oldValue, timer != nil, !isWorking else { return }
            timer?.cancel()
            timer = nil
            edited()
        }
    }

    private let work: @MainActor () async -> Void
    private var timer: Task<Void, Never>?
    private var isWorking = false
    private var mustGoOn = false
    /// How long the work took the last time. It never gets more than a tenth of the time.
    private var took: Duration = .zero

    public init(_ delay: Duration, _ work: @escaping @MainActor () async -> Void) {
        self.delay = delay
        self.work = work
    }

    public var isWaiting: Bool { timer != nil }

    /// Call after every edit. It costs nothing while the timer runs.
    public func edited() {
        guard delay > .zero else { return }
        guard timer == nil else {
            if isWorking { mustGoOn = true }
            return
        }
        let wait = max(delay, took * 10)
        timer = Task { [weak self] in
            try? await Task.sleep(for: wait, tolerance: wait / 10)
            guard !Task.isCancelled else { return }
            await self?.run()
        }
    }

    private func run() async {
        isWorking = true
        mustGoOn = false
        let start = ContinuousClock.now
        await work()
        took = ContinuousClock.now - start
        isWorking = false
        timer = nil
        if mustGoOn { edited() }
    }
}
