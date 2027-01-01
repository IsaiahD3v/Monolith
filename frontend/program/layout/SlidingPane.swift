import AppKit

/// Holds a pane of the window. While the pane slides, its content keeps its size and only its place changes,
/// so that no text is laid out again for every frame.
@MainActor
final class SlidingPane: NSViewController {
    /// The edge of the window it comes from.
    enum Edge { case left, right, bottom }

    let content: NSViewController
    private let edge: Edge
    /// The width, or for the bottom the height, that the content keeps. `nil`: as much as there is.
    private(set) var held: CGFloat?

    init(_ content: NSViewController, from edge: Edge) {
        self.content = content
        self.edge = edge
        super.init(nibName: nil, bundle: nil)
        addChild(content)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    func hold(_ size: CGFloat?) {
        held = size
        view.needsLayout = true
    }

    override func loadView() {
        view = NSView()
        view.wantsLayer = true
        view.clipsToBounds = true
        content.view.autoresizingMask = []
        view.addSubview(content.view)
    }

    override func viewDidLayout() {
        super.viewDidLayout()
        var frame = view.bounds
        if let held {
            switch edge {
            case .left: (frame.origin.x, frame.size.width) = (frame.width - held, held)
            case .right: frame.size.width = held
            case .bottom: (frame.origin.y, frame.size.height) = (frame.height - held, held)
            }
        }
        if content.view.frame != frame { content.view.frame = frame }
    }
}
