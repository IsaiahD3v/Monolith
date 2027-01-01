import AppKit

/// Hears of it when Git itself does something: a commit or a switch in the terminal, or by the agent. The core
/// leaves Git's own folder out of what it watches.
@MainActor
final class GitWatch {
    var onChange: (() -> Void)?
    private var source: DispatchSourceFileSystemObject?
    private var path: String?

    /// The top of a repository. Nil: nobody looks.
    func look(at root: String?) {
        let path = root.map { $0 + "/.git" }
        guard path != self.path else { return }
        source?.cancel()
        source = nil
        self.path = path
        guard let path else { return }
        let file = open(path, O_EVTONLY)
        guard file >= 0 else { return }
        // Every command that changes something makes and removes a lock file in there.
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: file, eventMask: [.write, .delete, .rename], queue: .main)
        source.setEventHandler { [weak self] in MainActor.assumeIsolated { self?.onChange?() } }
        source.setCancelHandler { Darwin.close(file) }
        source.resume()
        self.source = source
    }
}
