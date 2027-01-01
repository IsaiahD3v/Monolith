import AppKit
import MonolithKit

/// Brings the core's events to the main thread.
extension AppModel {
    /// `model.onEvent(TermData.self) { event in ... }`, on the main thread, in the order sent.
    /// `CoreLost` and `CoreRestarted` come the same way.
    func onEvent<E: CoreEvent>(_ type: E.Type, _ handler: @escaping @MainActor (E) -> Void) {
        client.onEvent(type) { event in
            DispatchQueue.main.async { MainActor.assumeIsolated { handler(event) } }
        }
    }

    /// The core started, stopped, or waits to be started again.
    func onCoreState(_ handler: @escaping @MainActor (CoreClient.State) -> Void) {
        client.onStateChange { state in
            DispatchQueue.main.async { MainActor.assumeIsolated { handler(state) } }
        }
    }
}
