import AppKit
import MonolithKit

/// Saves one document, or all of them.
extension EditorViewController {
    func saveCurrent() {
        guard let pane else { return }
        Task {
            if model.settings.formatsOnSave, !pane.document.isReadOnly { await formatter.format(pane.document) }
            await save(pane)
            if model.settings.checksCode { checker.check(pane.document, thoroughly: true) }
        }
    }

    /// For Run. Does nothing if there is nothing to save.
    func saveIfNeeded() async throws {
        guard let pane else { return }
        pane.endUndoStep()
        try await pane.document.save()
    }

    /// Saves every edited document. Shows the first one that can't be saved and throws its error.
    func saveAll(evenDeleted: Bool = true) async throws {
        var failed: (pane: CodePane, error: Error)?
        for pane in panes where pane.document.isEdited && (evenDeleted || pane.document.problem != .deleted) {
            do { try await pane.document.save() } catch { failed = failed ?? (pane, error) }
        }
        if let failed {
            show(failed.pane)
            throw failed.error
        }
    }

    /// Saves and leaves the reason in the bar if that fails.
    @discardableResult
    func save(_ pane: CodePane) async -> Bool {
        pane.endUndoStep()
        do {
            try await pane.document.save()
            return true
        } catch {
            if pane.document.problem == .changedOnDisk { mustSaveAfterKeeping = ObjectIdentifier(pane) }
            NSSound.beep()
            return false
        }
    }

    /// Writes the text somewhere else without the core, for when nothing else works.
    func saveCopy(of pane: CodePane) {
        guard let window = view.window, window.attachedSheet == nil else { return }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = pane.document.name
        panel.beginSheetModal(for: window) { [weak self] answer in
            guard answer == .OK, let url = panel.url else { return }
            do {
                try pane.document.copyData().write(to: url, options: .atomic)
            } catch {
                self?.model.present(error: error)
            }
        }
    }
}
