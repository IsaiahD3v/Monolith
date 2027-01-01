import MonolithKit
import SwiftUI

/// What the SwiftUI parts of the agent pane show, and what their buttons do.
@MainActor
final class AgentPaneState: ObservableObject {
    @Published var agent = AgentModel()
    @Published var problem: String?
    /// An agent works in the open folder, so without one there is nothing to start.
    @Published var hasFolder = false

    var onStart: () -> Void = {}
    var onSetUp: (AgentModel.Step) -> Void = { _ in }
    var onClose: () -> Void = {}
    var onOpenFolder: () -> Void = {}
    var onWebsite: (URL) -> Void = { _ in }
}
