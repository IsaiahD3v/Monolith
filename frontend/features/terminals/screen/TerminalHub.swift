import AppKit
import MonolithKit

/// Brings the core's output to the right terminal, for the bottom panel and the agent pane.
/// It works only when output comes in; there is no timer.
@MainActor
final class TerminalHub {
    private static var current: TerminalHub?

    /// The one hub for the app's model: output for a terminal that nobody knows yet must be kept once.
    static func shared(for model: AppModel) -> TerminalHub {
        if let current, current.model === model { return current }
        let hub = TerminalHub(model: model)
        current = hub
        return hub
    }

    /// What came before the answer that names the terminal. The core stops at 512 KiB by itself.
    struct Early {
        var data: [Data] = []
        var end: TerminalEnd?
    }

    let model: AppModel
    var sessions: [String: TerminalSession] = [:]
    var early: [String: Early] = [:]
    var closed: Set<String> = []

    /// How often the core was lost.
    var losses = 0

    /// Sessions with waiting output, taking turns.
    var waiting: [TerminalSession] = []

    var pacer = FeedPacer()

    private init(model: AppModel) {
        self.model = model
        model.onEvent(TermData.self) { [weak self] event in self?.received(event) }
        model.onEvent(TermExit.self) { [weak self] event in self?.exited(event) }
        model.onEvent(CoreLost.self) { [weak self] _ in self?.coreLost() }
        Attention.shared.onSeen.append { [weak self] in self?.catchUp() }
    }
}
