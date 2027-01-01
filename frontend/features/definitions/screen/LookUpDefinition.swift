import AppKit
import MonolithKit

/// Looks a name up while Command is held over it, so that the click has its answer.
extension EditorViewController {
    /// Command is held over a name: look it up, so that the click has its answer. Every shortcut also starts
    /// with Command, and a look through a large folder keeps all cores busy, so wait until it stays down.
    func hoverWithCommand(_ offset: Int?) {
        hover?.cancel()
        guard let pane, let offset, let name = pane.name(at: offset) else {
            pane?.underline(nil)
            return
        }
        hover = Task { [weak self, weak pane] in
            try? await Task.sleep(for: .milliseconds(200))
            guard !Task.isCancelled, let task = self?.definitions(of: name.text, name.range) else { return }
            let found = await task.value
            guard let self, let pane, self.pane === pane, let lookup = self.lookup, lookup.name == name.text,
                  lookup.range == name.range, pane.textView.isCommandHeld else { return }
            pane.underline(found?.isEmpty == false ? name.range : nil)
        }
    }

    /// One question for each name, however often the pointer moves over it.
    func definitions(of name: String, _ range: NSRange) -> Task<[SymbolFind.Symbol]?, Never> {
        if let lookup, lookup.name == name, lookup.range == range { return lookup.task }
        lookup?.task.cancel()
        let request = SymbolFind(name: name, path: currentPath)
        let task = Task { [client = model.client] in try? await client.send(request).symbols }
        lookup = (name, range, task)
        return task
    }
}
