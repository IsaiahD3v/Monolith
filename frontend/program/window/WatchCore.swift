import AppKit
import MonolithKit

/// Tells the user if the core keeps stopping.
extension MainWindowController {
    func coreChanged(_ state: CoreClient.State) {
        if state == .running { toldAboutCore = false }
        guard state == .waitingToRestart, !toldAboutCore, model.client.crashesInARow >= 3 else { return }
        toldAboutCore = true
        model.present(error: CoreError(.stopped, "Monolith’s helper, monolith-core, keeps stopping. Your text is safe in this window, "
            + "but it can’t be saved until the helper runs again. Monolith keeps trying."))
    }
}
