// What a change means for the rows on screen.

import Foundation

/// What a new listing did to a folder's rows.
public struct TreeMerge {
    /// Places in the old list.
    public var removed = IndexSet()
    /// Places in the new list, after the removals.
    public var inserted = IndexSet()
    /// Rows that stay but look different.
    public var updated: [TreeNode] = []
    /// The kept rows changed order; draw the whole folder again.
    public var needsReload = false
    /// Folders that were open last time and have now appeared.
    public var toExpand: [TreeNode] = []

    public var changesRows: Bool { needsReload || !removed.isEmpty || !inserted.isEmpty }
}

/// What to do after files changed.
public struct TreeRefresh {
    /// Folders on show, to list again now.
    public var list: [TreeNode] = []
    /// Closed folders whose rows were dropped; they are listed again when they are opened.
    public var dropped: [TreeNode] = []
}

public struct TreeMove {
    public let oldParent: TreeNode
    public let oldIndex: Int
    public let newParent: TreeNode
    /// Nil when the new folder has not been listed yet, so the row just disappears.
    public let newIndex: Int?
}

public enum NameProblem: Equatable, Sendable {
    case empty, slash, reserved, exists(String)

    public var message: String {
        switch self {
        case .empty: return "Type a name."
        case .slash: return "A name can’t contain a slash."
        case .reserved: return "This name can’t be used."
        case .exists(let name): return "“\(name)” is already here."
        }
    }
}
