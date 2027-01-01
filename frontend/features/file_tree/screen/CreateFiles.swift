import AppKit
import MonolithKit

/// Makes files and folders, and copies of them.
extension FileTreeViewController {
    func create(_ path: String, isFolder: Bool, in folder: TreeNode) {
        Task {
            do {
                if isFolder {
                    _ = try await model.client.send(FileMkdir(path: path))
                } else {
                    _ = try await model.client.send(FileCreate(path: path))
                }
                await list(folder)
                guard let node = tree?.node(at: path) else { return }
                select(node)
                if !isFolder { model.openFile(path, line: 1) } // with a line, the code takes the focus
            } catch {
                model.present(error: error)
            }
        }
    }

    func duplicate(_ node: TreeNode) {
        guard let tree, let folder = node.parent else { return }
        let from = node.path
        let to = join(folder.path, tree.copyName(of: node))
        Task {
            do {
                try await Task.detached { try FileManager.default.copyItem(atPath: from, toPath: to) }.value
                await list(folder)
                if let copy = self.tree?.node(at: to) { select(copy) }
            } catch {
                model.present(error: error)
            }
        }
    }
}
