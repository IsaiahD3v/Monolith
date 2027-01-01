import AppKit
import MonolithKit

/// Opens what the user picked, dropped or had open the last time.
extension MainWindowController {
    /// Folders and files from the open panel, Open Recent, Finder, the Dock or the command line.
    func open(_ urls: [URL]) {
        enter()
        window?.makeKeyAndOrderFront(nil) // it may be in the Dock
        Task {
            var files: [String] = []
            for url in urls {
                var isFolder: ObjCBool = false
                guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isFolder) else {
                    model.present(error: CoreError(.notFound, "“\(url.path)” doesn’t exist."))
                    continue
                }
                if isFolder.boolValue { await openFolder(url.path) } else { files.append(url.path) }
            }
            editor.open(paths: files)
        }
    }

    /// Opens the folder of the last time. Nothing in it is run. If it is gone, Monolith starts empty.
    func restoreLastFolder() {
        guard let folder = model.settings.lastFolder, FileManager.default.fileExists(atPath: folder) else { return }
        toolbar.hasFolder = true // now, so that the Open button doesn't show for a moment
        Task {
            await openFolder(folder)
            toolbar.hasFolder = model.rootPath != nil
        }
    }

    private func openFolder(_ path: String) async {
        do { try await model.openFolder(path) } catch { model.present(error: error) }
    }

    /// Another folder is open: show what it showed the last time.
    func showFolder(_ root: String?) {
        toolbar.hasFolder = root != nil
        let state = model.folderState
        split.isAgentOpen = state.agentVisible
        // A folder that is open for the first time keeps it as it is.
        split.isSourceOpen = (state.sourceVisible ?? split.isSourceOpen) && model.settings.sourceInPane
        split.setVisible(.tree, state.treeVisible)
        if let file = state.openFile, FileManager.default.fileExists(atPath: file) { editor.open(path: file) }
        refresh()
    }

    func showOpenPanel() {
        guard let window else { return }
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = true
        panel.message = "Choose a folder, or files"
        panel.beginSheetModal(for: window) { [weak self] response in
            if response == .OK { self?.open(panel.urls) }
        }
    }

    /// Without an open folder, macOS asks where the new file goes.
    func newFileAnywhere() {
        guard let window else { return }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "Untitled.txt"
        panel.prompt = "Create"
        panel.message = "Name the new file with its ending, such as main.go"
        panel.isExtensionHidden = false
        panel.beginSheetModal(for: window) { [weak self] response in
            guard response == .OK, let self, let url = panel.url else { return }
            do {
                try Data().write(to: url) // macOS has asked before replacing a file
                open([url])
            } catch {
                model.present(error: error)
            }
        }
    }
}
