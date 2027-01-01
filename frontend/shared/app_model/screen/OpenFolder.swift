import AppKit
import MonolithKit

/// Opens a folder, and remembers what was open in it.
extension AppModel {
    func openFolder(_ path: String) async throws {
        let answer = try await client.send(WorkspaceOpen(path: path))
        rootPath = answer.root
        settings.lastFolder = answer.root
        NSDocumentController.shared.noteNewRecentDocumentURL(URL(fileURLWithPath: answer.root, isDirectory: true))
        rootHandlers.forEach { $0(answer.root) }
    }

    /// What is remembered for the open folder. Setting it saves it.
    var folderState: FolderState {
        get { rootPath.map { settings.folderState($0) } ?? FolderState() }
        set { if let rootPath { settings.setFolderState(newValue, for: rootPath) } }
    }
}
