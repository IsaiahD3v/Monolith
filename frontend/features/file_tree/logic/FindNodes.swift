import Foundation

/// Finds rows by their path, and the one to select next.
extension TreeModel {
    public func node(at path: String) -> TreeNode? {
        guard let names = names(to: path) else { return nil }
        var node = root
        for name in names {
            guard let child = node.children.first(where: { $0.name == name && !$0.isDraft }) else { return nil }
            node = child
        }
        return node
    }

    /// The names on the way from the root to a path, or nil if it isn't inside the root.
    public func names(to path: String) -> [String]? {
        if path == root.name { return [] }
        let prefix = root.name.hasSuffix("/") ? root.name : root.name + "/"
        guard path.hasPrefix(prefix) else { return nil }
        return path.dropFirst(prefix.count).split(separator: "/").map(String.init)
    }

    /// Open folders, to remember for next time.
    public var expandedPaths: [String] {
        var paths = remembered
        func walk(_ node: TreeNode) {
            for child in node.children where child.isFolder {
                if child.isExpanded { paths.insert(child.path) }
                walk(child)
            }
        }
        walk(root)
        return paths.sorted()
    }

    /// The row to select when this one goes away: the next one, the one before, or the folder.
    public func neighbour(of node: TreeNode) -> TreeNode? {
        guard let parent = node.parent, let index = parent.children.firstIndex(where: { $0 === node }) else { return nil }
        if index + 1 < parent.children.count { return parent.children[index + 1] }
        if index > 0 { return parent.children[index - 1] }
        return parent === root ? nil : parent
    }

    static func parentPath(_ path: String) -> String {
        guard let slash = path.lastIndex(of: "/") else { return path }
        return slash == path.startIndex ? "/" : String(path[..<slash])
    }
}
