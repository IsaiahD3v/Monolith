import Foundation

/// Notices what other programs do to the file, and loses nothing.
extension Document {
    /// Looks whether the file is still the one we know. Call it when something may have changed it.
    public func checkDisk() async {
        if isChecking { mustCheckAgain = true; return }
        isChecking = true
        defer { isChecking = false }
        repeat {
            mustCheckAgain = false
            while let running = saving { _ = try? await running.value }
            let (saves, path) = (self.saves, self.path)
            /// Whether an answer from the disk still says something about this document.
            func isCurrent() -> Bool { saves == self.saves && path == self.path }
            do {
                let found = try await core.version(of: path)
                guard isCurrent() else { mustCheckAgain = true; continue }
                if found == version {
                    isMissing = false
                    other = nil
                    attempts = []
                    if problem == .deleted || problem == .changedOnDisk { set(problem: nil) }
                    textChanged()
                } else if found != other?.version {
                    let file = try await core.read(path)
                    guard isCurrent() else { mustCheckAgain = true; continue }
                    take(file)
                }
            } catch let error as CoreError where error.code == .notFound {
                guard isCurrent() else { mustCheckAgain = true; continue }
                if isMissing { continue }
                try? await Task.sleep(for: deletedDelay)
                guard isCurrent() else { mustCheckAgain = true; continue }
                do {
                    _ = try await core.version(of: path)
                    mustCheckAgain = true
                } catch let error as CoreError where error.code == .notFound {
                    guard isCurrent() else { mustCheckAgain = true; continue }
                    isMissing = true
                    other = nil
                    isEdited = true
                    set(problem: .deleted)
                } catch {}
            } catch {
                // No answer, or no longer a text. Nothing here depends on it: a save finds out by itself.
            }
        } while mustCheckAgain
    }

    /// Compares the file on disk with the text here and does what is safe.
    func take(_ file: FileRead.Response) {
        let onDisk = TextStamp(file.text as NSString), here = TextStamp(text())
        isReadOnly = file.readonly
        unreadable = file.unreadable ?? 0
        if onDisk == here || onDisk == saved || attempts.contains(onDisk) {
            // Nothing new for the user: only the line endings, the version or our own save.
            adopt(onDisk, version: file.version, format: file)
        } else if here == saved {
            load(file, onDisk)
        } else {
            isMissing = false
            attempts = []
            other = file
            isEdited = true
            set(problem: .changedOnDisk)
        }
    }

    /// The user's text wins. It stays unsaved until they save, which then replaces the version they were told about.
    public func keepMine() {
        guard problem == .changedOnDisk, let file = other else { return }
        adopt(TextStamp(file.text as NSString), version: file.version, format: file)
    }

    /// The file wins. Undo brings the user's text back.
    public func loadFromDisk() {
        guard problem == .changedOnDisk, let file = other else { return }
        load(file, TextStamp(file.text as NSString))
    }

    private func load(_ file: FileRead.Response, _ stamp: TextStamp) {
        isApplying = true
        apply(TextEdit.changes(from: text(), to: file.text as NSString))
        isApplying = false
        adopt(stamp, version: file.version, format: file)
    }

    /// Another encoding in Settings could make another text of this file.
    public var dependsOnReading: Bool { isLocked || encoding != .utf8 && encoding != .utf8BOM }

    /// Reads the file in the encoding that is chosen now. Not while there is unsaved text. True: it was read.
    public func readAgain() async -> Bool {
        let before = saves
        guard !isEdited, saving == nil, let file = try? await core.read(path), before == saves, !isEdited else { return false }
        take(file)
        return true
    }

    /// The file was renamed or moved by the app itself.
    public func moved(to newPath: String) {
        path = newPath
        saves += 1
        onChange()
    }
}
