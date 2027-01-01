import AppKit
import MonolithKit

/// Offers to install what the current file needs.
extension MainWindowController {
    /// Offers what the current file needs: once by itself for each language, and at every click on Run.
    func offerInstall(asked: Bool = false) {
        guard let offer = run.offer, let window, !installPopover.isShown else { return }
        if !asked {
            guard window.isKeyWindow, !offered.contains(offer.languageID),
                  !model.settings.declinedInstalls.contains(offer.languageID) else { return }
        }
        offered.insert(offer.languageID)
        installPopover.show(offer, under: toolbar.runView, install: { [weak self] in self?.install(offer) }, notNow: { [weak self] in
            self?.model.settings.declinedInstalls.insert(offer.languageID)
        })
    }

    func install(_ offer: InstallOffer) {
        model.settings.declinedInstalls.remove(offer.languageID)
        if case .website(let url) = offer.way {
            NSWorkspace.shared.open(url)
            return
        }
        Task {
            do {
                let size = terminal.gridSize
                let started = try await model.client.send(LangInstall(path: offer.path, cols: size.cols, rows: size.rows))
                terminal.showRun(termID: started.termID, title: started.title)
            } catch {
                model.present(error: error)
            }
        }
    }

    func lookForMissing() {
        if run.language?.missing != nil { detectLanguage() }
    }
}
