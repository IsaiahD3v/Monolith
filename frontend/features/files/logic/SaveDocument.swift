import Foundation

/// Writes the text, and never over a change by somebody else.
extension Document {
    /// Whether autosave may write it: never while the user has to decide something first.
    public var canAutosave: Bool {
        if case .saveFailed = problem { return isEdited && !isReadOnly }
        return isEdited && !isReadOnly && problem == nil
    }

    /// Writes the text if there is something to save. Throws if it could not; `problem` then says why.
    /// Text typed while it runs stays marked as edited.
    public func save() async throws {
        while let running = saving { _ = try? await running.value }
        guard isEdited else { return }
        saves += 1
        let task = Task {
            // Cleared in here: whoever waits for this task must find it gone.
            defer { self.saving = nil; self.saves += 1 }
            try await self.write()
        }
        saving = task
        try await task.value
    }

    private func write() async throws {
        var last: Error = CoreError(.io, "The file keeps changing on disk.")
        var tried = attempts
        for _ in 0..<3 {
            do {
                if isMissing { try await makeAgain() }
                if !isEdited { return }
                if problem == .changedOnDisk {
                    throw CoreError(.conflict, "“\(name)” was changed by another program. Choose which text to keep.")
                }
            } catch {
                return try fail(error)
            }
            let text = String(self.text())
            sinceWrite = DirtyRange()
            let request = FileWrite(path: path, text: text, version: version, encoding: encoding,
                                    eol: isNew ? eol : nil)         // without it, the endings on disk stay as they are
            do {
                let answer = try await core.write(request)
                dirty = sinceWrite
                adopt(TextStamp(text as NSString), version: answer.version, keepsDirty: true)
                return
            } catch {
                last = error
                switch (error as? CoreError)?.code {
                // The file isn't what we thought, the core forgot that we may write here, or it is unclear
                // whether the text was written. Looking at the file settles all of them.
                case .conflict, .notFound, .outsideRoot, .stopped, .timeout:
                    tried.append(TextStamp(text as NSString))
                    attempts = tried
                    do {
                        take(try await core.read(path))
                        if !isEdited { return }
                    } catch let error as CoreError where error.code == .notFound {
                        isMissing = true
                    } catch {
                        return try fail(error)
                    }
                default:
                    return try fail(error)
                }
            }
        }
        try fail(last)
    }

    /// Makes a file that was gone again, empty, so that the write that follows has a version to check.
    /// Another program may have made a new one, and that must not be lost.
    private func makeAgain() async throws {
        attempts.append(TextStamp(""))       // if this stops halfway, the empty file must not count as news
        do {
            try await core.create(path)
        } catch let error as CoreError where error.code == .exists {
            return take(try await core.read(path))
        }
        let file = try await core.read(path)
        guard file.text.isEmpty else { return take(file) }
        adopt(TextStamp(""), version: file.version)
        isNew = true
    }

    private func fail(_ error: Error) throws {
        textChanged()
        // If everything was undone in the meantime, there is nothing left to save.
        if isEdited, problem != .changedOnDisk { set(problem: .saveFailed(error.localizedDescription)) }
        throw error
    }

    /// The bytes of the text for a copy elsewhere, written without the core.
    public func copyData() -> Data {
        var text = String(self.text())
        if eol == .crlf { text = text.replacingOccurrences(of: "\n", with: "\r\n") }
        switch encoding {
        case .utf8: return Data(text.utf8)
        case .utf8BOM: return Data([0xEF, 0xBB, 0xBF]) + Data(text.utf8)
        case .utf16LE: return Data([0xFF, 0xFE]) + (text.data(using: .utf16LittleEndian) ?? Data())
        case .utf16BE: return Data([0xFE, 0xFF]) + (text.data(using: .utf16BigEndian) ?? Data())
        // A letter it doesn't have may be why the copy is made.
        case .western: return text.data(using: .windowsCP1252) ?? Data(text.utf8)
        }
    }
}
