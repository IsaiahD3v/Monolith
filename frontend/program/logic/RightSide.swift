/// The right side of the window has room for one pane. Source control lies over the coding agent for as long as it
/// is open, and the looks over both.
public struct RightSide: Equatable, Sendable {
    public enum Pane: CaseIterable, Sendable { case agent, source, looks }

    /// Whether the agent is open, also underneath the others.
    public var agent = false
    public var source = false
    public var looks = false

    /// The user wants to see nothing of the agent. Where it was is kept.
    public var hidesAgent = false

    public init() {}

    public var shown: Pane? { looks ? .looks : source ? .source : agent && !hidesAgent ? .agent : nil }

    /// A click on the button of a pane: it comes to the front, or goes away if it was there.
    public mutating func toggle(_ pane: Pane) {
        let isShown = shown == pane
        switch pane {
        case .looks: looks.toggle()
        case .source:
            source = !isShown
            looks = false
        case .agent:
            if hidesAgent { return }
            agent = !isShown
            source = false
            looks = false
        }
    }

    /// The divider was dragged to the edge.
    public mutating func close() { (agent, source, looks) = (false, false, false) }

    /// It was dragged out again.
    public mutating func open() {
        if hidesAgent { looks = true } else { agent = true }
    }
}
