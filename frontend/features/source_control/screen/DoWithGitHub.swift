import AppKit
import MonolithKit

/// Opens a repository from GitHub, and puts the open folder on GitHub.
extension SourceStore {
    func open(_ new: Page) {
        page = new
        gitHub.look(again: gitHub.login == nil)
    }

    func closePage() {
        gitHub.cancel()
        page = nil
    }

    /// Asks where the new folder goes, downloads, and opens it.
    func askWhereToPut(_ repository: Repository, branch: String?) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Choose"
        panel.message = "Where should the new folder “\(repository.shortName)” go?"
        if let root = model.rootPath { panel.directoryURL = URL(fileURLWithPath: root).deletingLastPathComponent() }
        guard panel.runModal() == .OK, let folder = panel.url?.path else { return }
        download(repository, branch: branch, to: folder)
    }

    func download(_ repository: Repository, branch: String?, to folder: String) {
        run("Downloading…", saving: true, needsFolder: false) { [self] in
            let path = try await model.client.send(GitHubClone(name: repository.name, branch: branch, folder: folder)).path
            page = nil
            try await model.openFolder(path)
            onDownloaded?()
            // It was there before, with another branch.
            guard let branch, try await model.client.send(GitStatus()).branch != branch else { return }
            _ = try await model.client.send(GitSwitch(name: branch, create: false))
        }
    }

    /// A new repository for the open folder.
    func publish(name: String, isPrivate: Bool) {
        run("Publishing…") { [self] in
            try await connect(to: try await model.client.send(GitHubCreate(name: name, private: isPrivate)).name)
        }
    }

    /// The open folder gets a repository that is on GitHub already.
    func connect(_ repository: Repository) {
        run("Connecting…") { [self] in try await connect(to: repository.name) }
    }

    private func connect(to name: String) async throws {
        _ = try await model.client.send(GitConnect(name: name))
        page = nil
        let now = try await model.client.send(GitStatus())
        // Where the server has nothing yet, the commits go there at once. Otherwise the user decides what comes first.
        if now.head != nil, now.branch != nil, now.upstream == nil { _ = try await model.client.send(GitSync(.push)) }
    }

    func openOnGitHub() {
        if let name = status?.github, let url = URL(string: "https://github.com/" + name) { NSWorkspace.shared.open(url) }
    }
}
