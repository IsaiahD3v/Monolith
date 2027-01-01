import Foundation

/// One row of the file tree. The same object stays in use while its file exists, so the
/// outline view keeps the row's selection, expansion and place. Rows exist only for folders
/// that were opened, and are kept small: a name, two references and a few bits.
public final class TreeNode {
    public enum Kind: UInt8, Sendable { case file, folder, brokenLink }

    private struct Flags: OptionSet {
        let rawValue: UInt8
        static let link = Flags(rawValue: 1), ignored = Flags(rawValue: 2), draft = Flags(rawValue: 4)
        static let loaded = Flags(rawValue: 8), expanded = Flags(rawValue: 16)
    }

    public internal(set) var name: String
    public internal(set) weak var parent: TreeNode?
    public internal(set) var children: [TreeNode] = []
    /// The newest listing asked for; answers to older ones are dropped.
    var listing: UInt32 = 0
    public internal(set) var kind: Kind
    private var flags: Flags = []

    init(name: String, kind: Kind, isDraft: Bool = false, parent: TreeNode?) {
        self.name = name
        self.kind = kind
        self.parent = parent
        if isDraft { flags = .draft }
    }

    private subscript(flag: Flags) -> Bool {
        get { flags.contains(flag) }
        set { if newValue { flags.insert(flag) } else { flags.remove(flag) } }
    }

    public internal(set) var isLink: Bool { get { self[.link] } set { self[.link] = newValue } }
    public internal(set) var isIgnored: Bool { get { self[.ignored] } set { self[.ignored] = newValue } }
    /// A new file or folder whose name is still being typed.
    public var isDraft: Bool { self[.draft] }
    /// False until the folder was listed, and again after its rows were dropped.
    public internal(set) var isLoaded: Bool { get { self[.loaded] } set { self[.loaded] = newValue } }
    public internal(set) var isExpanded: Bool { get { self[.expanded] } set { self[.expanded] = newValue } }

    public var isFolder: Bool { kind == .folder }
    public var needsListing: Bool { isFolder && !isLoaded }

    /// The root's name is its whole path.
    public var path: String {
        guard let parent else { return name }
        let folder = parent.path
        return folder.hasSuffix("/") ? folder + name : folder + "/" + name
    }

    public func isInside(_ folder: TreeNode) -> Bool {
        var node: TreeNode? = self
        while let current = node {
            if current === folder { return true }
            node = current.parent
        }
        return false
    }
}

extension TreeEntry {
    var nodeKind: TreeNode.Kind {
        if isFolder { return .folder }
        return targetKind == .missing ? .brokenLink : .file
    }
}
