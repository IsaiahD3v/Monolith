import AppKit
import MonolithKit

/// What the user can do: each says what it does while it does it, and looks again afterwards.
extension SourceStore {
    func run(_ what: String, saving: Bool = false, needsFolder: Bool = true, _ work: @escaping () async throws -> Void) {
        guard !isBusy, model.rootPath != nil || !needsFolder else { return }
        busy = what
        problem = nil
        Task {
            do {
                if saving { try await onSave?() }
                try await work()
            } catch let error as CoreError where error.code == .noIdentity {
                asksWho = true
            } catch {
                tell(error)
            }
            await refresh()
            busy = nil
        }
    }

    func makeCommit() {
        guard canCommit, let status else { return }
        let (title, text, files) = (title, text, chosen)
        run("Committing…", saving: true) { [self] in
            if status.merging { try checkMarks(files, in: status.root) }
            // Exactly the files that were ticked, unless it has to be all of them.
            let isAll = status.merging || status.truncated && leftOut.isEmpty
            let done = try await model.client.send(GitCommit(title: title, text: text, paths: isAll ? [] : files.flatMap(\.paths)))
            last = (done.id, title, text)
            (self.title, self.text, leftOut) = ("", "", [])
        }
    }

    /// Git itself doesn't mind when its own marks are committed.
    private func checkMarks(_ files: [ChangedFile], in root: String?) throws {
        guard let root else { return }
        for file in files where file.state == .conflict {
            guard let text = try? String(contentsOfFile: root + "/" + file.path, encoding: .utf8), Words.hasMarks(text) else { continue }
            throw CoreError(.merge, "\(file.name) still has both versions in it. Keep the lines you want, and take out the ones with <<<<<<<, ======= and >>>>>>>.")
        }
    }

    /// The name and the email were asked for. Then the commit goes on.
    func saveWho() {
        let (name, email) = (name, email.trimmingCharacters(in: .whitespaces))
        run("Saving…") { [self] in
            _ = try await model.client.send(GitIdentity(name: name, email: email))
            asksWho = false
            DispatchQueue.main.async { [weak self] in self?.makeCommitOnceFree() }
        }
    }

    private func makeCommitOnceFree() {
        Task {
            while isBusy { try? await Task.sleep(nanoseconds: 50_000_000) }
            makeCommit()
        }
    }

    func undoCommit() {
        guard let last else { return }
        run("Taking it back…") { [self] in
            _ = try await model.client.send(GitUndo(id: last.id))
            self.last = nil
            if title.isEmpty { (title, text) = (last.title, last.text) }
        }
    }

    func sync(_ action: GitSync.Action) {
        let what = switch action {
        case .fetch: "Looking…"
        case .pull: "Pulling…"
        case .push: "Pushing…"
        }
        run(what, saving: action == .pull) { [self] in _ = try await model.client.send(GitSync(action)) }
    }

    func switchTo(_ branch: String) {
        run("Switching…", saving: true) { [self] in _ = try await model.client.send(GitSwitch(name: branch, create: false)) }
    }

    func askForBranch() {
        let alert = NSAlert()
        alert.messageText = "New Branch"
        alert.informativeText = "It starts where you are now, and takes your changes along."
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 240, height: 24))
        field.placeholderString = "name"
        alert.accessoryView = field
        alert.addButton(withTitle: "Create")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = field
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        // Git allows no spaces.
        let name = field.stringValue.split(separator: " ").joined(separator: "-")
        if !name.isEmpty { run("Creating…", saving: true) { [self] in _ = try await model.client.send(GitSwitch(name: name, create: true)) } }
    }

    func start() { run("Starting…") { [self] in _ = try await model.client.send(GitInit()) } }
    func install() { run("Asking macOS…") { [self] in _ = try await model.client.send(GitInstall()) } }

    func open(_ file: ChangedFile) {
        if let root = status?.root, file.state != .deleted { onOpenFile?(root + "/" + file.path) }
    }

    // MARK: Throwing away

    func askToDiscard(_ file: ChangedFile) {
        guard file.state != .conflict else { return }
        let alert = NSAlert()
        alert.messageText = file.state == .new ? "Delete “\(file.name)”?" : "Discard the changes in “\(file.name)”?"
        alert.informativeText = file.state == .deleted ? "The file comes back as it was in the last commit." : "Your version goes to the Trash, in case you want it back."
        alert.addButton(withTitle: file.state == .new ? "Delete" : "Discard")
        alert.addButton(withTitle: "Cancel")
        alert.buttons.first?.hasDestructiveAction = true
        if alert.runModal() == .alertFirstButtonReturn { discard(file) }
    }

    func discard(_ file: ChangedFile) {
        guard let root = status?.root else { return }
        run("Discarding…", saving: true) { [self] in
            let path = root + "/" + file.path
            switch file.state {
            case .new, .renamed:
                try FileManager.default.trashItem(at: URL(fileURLWithPath: path), resultingItemURL: nil)
                model.trashed(path)
            case .changed: try trashCopy(of: path)
            case .deleted, .conflict: break
            }
            let isNew = file.state == .new || file.state == .renamed
            let old = file.state == .renamed ? file.from.map { [$0] } ?? [] : file.state == .new ? [] : [file.path]
            _ = try await model.client.send(GitDiscard(paths: old, new: isNew ? [file.path] : []))
        }
    }

    private func trashCopy(of path: String) throws {
        let files = FileManager.default
        var isFolder: ObjCBool = false
        guard files.fileExists(atPath: path, isDirectory: &isFolder), !isFolder.boolValue else { return }
        let folder = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: folder) }
        let copy = folder.appendingPathComponent(Paths.name(path))
        try files.copyItem(at: URL(fileURLWithPath: path), to: copy)
        try files.trashItem(at: copy, resultingItemURL: nil)
    }
}
