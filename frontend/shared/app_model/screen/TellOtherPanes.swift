import AppKit
import MonolithKit

/// How the panes reach each other without knowing each other.
extension AppModel {
    /// Called after another folder has been opened.
    func onRootChange(_ handler: @escaping (String?) -> Void) { rootHandlers.append(handler) }

    /// Called after the app itself renamed or moved a file or folder. Everything inside it moved too.
    func onMove(_ handler: @escaping (_ from: String, _ to: String) -> Void) { moveHandlers.append(handler) }

    /// The tree calls this after a rename or move.
    func moved(from: String, to: String) { moveHandlers.forEach { $0(from, to) } }

    /// The tree calls this after it moved a file or folder to the Trash.
    func trashed(_ path: String) { trashedAction?(path) }

    func openFile(_ path: String, line: Int? = nil, column: Int? = nil) { openFileAction?(path, line, column) }

    /// A new shell in Monolith's own terminal. `nil`: in the open folder.
    func openShell(cwd: String?) { openShellAction?(cwd ?? rootPath) }
}
