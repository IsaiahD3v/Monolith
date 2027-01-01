import AppKit
import MonolithKit
import SwiftUI

/// The right pane: Claude Code, or another agent from the Window menu, in a terminal of its own.
/// An agent is started, installed or signed in only when the user clicks for it.
@MainActor
final class AgentPaneViewController: NSViewController {
    /// The agent of one folder. It stays when another folder is opened, so its work isn't lost.
    struct Entry {
        var agent = AgentModel()
        var session: TerminalSession?
    }

    /// The button for it was clicked.
    var onOpenFolder: (() -> Void)?

    let model: AppModel
    let hub: TerminalHub
    let host: TerminalHostView
    let state = AgentPaneState()
    var root: String?
    var entries: [String: Entry] = [:]
    var knownAgents: [AgentList.Agent] = []
    var signedIn: Bool?
    var card: NSView?
    var asking: Task<Void, Never>?

    init(model: AppModel) {
        self.model = model
        hub = TerminalHub.shared(for: model)
        host = TerminalHostView(settings: model.settings) { Theme.paneBackground }
        super.init(nibName: nil, bundle: nil)
        state.onStart = { [weak self] in self?.restart() }
        state.onSetUp = { [weak self] step in self?.setUp(step) }
        state.onClose = { [weak self] in self?.close() }
        state.onOpenFolder = { [weak self] in self?.onOpenFolder?() }
        state.onWebsite = { url in NSWorkspace.shared.open(url) }
        model.onRootChange { [weak self] root in self?.show(root: root) }
        model.onEvent(CoreRestarted.self) { [weak self] _ in self?.look() }
    }

    required init?(coder: NSCoder) { fatalError("not used") }
    func focusAgent() { host.focus() }

    /// Agents that still run, in any folder, for the question before quitting.
    var busyTitles: [String] {
        entries.values.filter { $0.session?.isRunning == true }.map(\.agent.name)
    }

    var isRunning: Bool { entry.session?.isRunning == true }

    /// Makes the views follow the model.
    func update() {
        state.agent = entry.agent
        guard isViewLoaded else { return }
        let session = entry.session
        host.isHidden = session == nil
        host.show(session)
        card?.isHidden = session != nil
        if entry.agent.phase == .idle, asking == nil { look() }
    }

    override func loadView() {
        let header = NSHostingView(rootView: AgentHeader(state: state))
        let list = NSHostingView(rootView: AgentCard(state: state))
        // The pane decides how wide these are, not their contents.
        header.sizingOptions = [.intrinsicContentSize]
        list.sizingOptions = []
        card = list

        let content = NSView()
        for part in [header, list, host] as [NSView] {
            part.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(part)
        }
        header.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        header.setContentHuggingPriority(.defaultLow, for: .horizontal)
        header.setContentHuggingPriority(.required, for: .vertical)
        header.topAnchor.constraint(equalTo: content.safeAreaLayoutGuide.topAnchor).isActive = true
        header.leadingAnchor.constraint(equalTo: content.leadingAnchor).isActive = true
        header.trailingAnchor.constraint(equalTo: content.trailingAnchor).isActive = true
        for part in [list, host] as [NSView] {
            part.topAnchor.constraint(equalTo: header.bottomAnchor).isActive = true
            part.leadingAnchor.constraint(equalTo: content.leadingAnchor).isActive = true
            part.trailingAnchor.constraint(equalTo: content.trailingAnchor).isActive = true
            part.bottomAnchor.constraint(equalTo: content.bottomAnchor).isActive = true
        }
        view = content
        update()
    }
}
