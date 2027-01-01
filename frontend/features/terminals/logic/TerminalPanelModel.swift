import Foundation

/// The rules of the bottom panel: which tabs there are, and when the panel shows and hides.
/// Only the methods here change whether it is visible; hiding never ends a program.
public struct TerminalPanelModel {
    public var tabs: [TerminalTab] = []
    public var selectedID: Int?
    public var isVisible = false
    public var isPinned: Bool
    var nextID = 1
    public init(isPinned: Bool = false) { self.isPinned = isPinned }
    public var selected: TerminalTab? { tabs.first { $0.id == selectedID } }

    /// The run that Stop acts on: the selected one if it is running, else the newest running one.
    public var currentRun: TerminalTab? {
        if let selected, selected.kind == .run, selected.isRunning { return selected }
        return tabs.last { $0.kind == .run && $0.isRunning }
    }
}
