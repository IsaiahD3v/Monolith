import AppKit
import MonolithKit

/// What Run does: finds out the language, saves, starts.
extension MainWindowController {
    func updateRun() {
        run.isRunning = terminal.isRunActive
        toolbar.show(run: run)
    }

    func detectLanguage() {
        detection?.cancel()
        guard let path = run.path else { return }
        detection = Task { [weak self] in
            guard let answer = try? await self?.model.client.send(LangDetect(path: path)), let self else { return }
            self.run.detected(answer, for: path)
            self.updateRun()
            self.offerInstall()
        }
    }

    func startRun() {
        updateRun()
        if !run.isRunning, run.offer != nil { return offerInstall(asked: true) }
        guard run.canRun, let path = run.path else { return NSSound.beep() }
        run.isStarting = true
        updateRun()
        Task {
            do {
                try await editor.saveIfNeeded()
                let size = terminal.gridSize
                let started = try await model.client.send(RunStart(path: path, cols: size.cols, rows: size.rows))
                terminal.showRun(termID: started.termID, title: started.title) // takes the focus too
            } catch {
                model.present(error: error)
            }
            run.isStarting = false
            updateRun()
        }
    }
}
