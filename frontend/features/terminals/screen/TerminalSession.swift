import AppKit
import MonolithKit
import SwiftTerm

/// One terminal: its view and its place in the core. It lives on while it is hidden.
/// This is the only file that knows SwiftTerm.
@MainActor
final class TerminalSession {
    let kind: TermKind
    /// Called after new output was fed.
    var onOutput: (() -> Void)?
    /// Called once, after the last output was fed.
    var onEnd: ((TerminalEnd) -> Void)?

    /// Called when the view is about to draw. Only for measuring.
    var onDraw: (() -> Void)? { didSet { terminal.notifyUpdateChanges = onDraw != nil } }

    private(set) var termID: String?
    private(set) var end: TerminalEnd?
    var pid: Int32?
    /// The user closed it; whatever still comes is dropped.
    var isClosed = false

    // For NameTabsByProgram.swift.
    var lastOutput = 0.0
    var isLooking = false

    let client: CoreClient
    private let terminal: TerminalView
    private var queue = TerminalOutputQueue()
    /// The end came, but output is still waiting.
    private var pendingEnd: TerminalEnd?
    /// Typed before the core answered.
    var earlyInput = Data()
    private var sentSize: (cols: Int, rows: Int)?
    private var resizeWork: DispatchWorkItem?
    private var style: TerminalStyle?

    static let scrollback = 5000

    init(kind: TermKind, client: CoreClient) {
        self.kind = kind
        self.client = client
        var options = TerminalOptions.default
        options.scrollback = Self.scrollback
        options.cursorStyle = .steadyBlock
        options.maximumOscBytes = 1024 * 1024
        terminal = PastingTerminalView(frame: .zero, font: nil, options: options)
        terminal.terminalDelegate = self
        // Links react to the pointer only while Command is held.
        terminal.linkHighlightMode = .hoverWithModifier
        terminal.setAccessibilityLabel("Terminal")
    }

    var view: NSView { terminal }
    var isRunning: Bool { end == nil }
    /// The text of the line the cursor is in.
    var cursorLine: String {
        let screen = terminal.getTerminal()
        return screen.getLine(row: screen.getCursorLocation().y)?.translateToString(trimRight: true) ?? ""
    }
    var gridSize: (cols: Int, rows: Int) { (terminal.getTerminal().cols, terminal.getTerminal().rows) }

    /// A run or an agent is busy while it runs; a shell only while a program runs in front in it.
    var isBusy: Bool {
        guard isRunning else { return false }
        return kind != .shell || processInFront != nil
    }

    /// What runs in front in a shell, and has a process group of its own there. Nil: the shell itself is in front.
    var processInFront: pid_t? {
        guard isRunning, let pid else { return nil }
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size, info.e_tpgid != info.pbi_pgid else { return nil }
        return pid_t(bitPattern: info.e_tpgid)
    }

    /// The terminal is open. `size` is what the core was told, if that is known.
    func attach(_ termID: String, size: (cols: Int, rows: Int)?) {
        self.termID = termID
        sentSize = size
        sendSize()
        if !earlyInput.isEmpty {
            client.post(TermInput(termID: termID, data: earlyInput))
            earlyInput = Data()
        }
    }

    func receive(_ data: Data) { queue.append(data) }

    func ended(_ end: TerminalEnd) {
        pendingEnd = end
        if queue.isEmpty { finish() }
    }

    /// The core is gone, and with it everything that ran in it.
    func lost() {
        guard isRunning else { return }
        termID = nil
        ended(.lost)
    }

    /// Feeds one slice and acknowledges it. Returns true if more is waiting.
    func feed() -> Bool {
        if let slice = queue.next() {
            drawSoon()
            terminal.feed(byteArray: ArraySlice(slice))
            if let bytes = queue.fed(slice.count), let termID {
                client.post(TermAck(termID: termID, bytes: bytes))
            }
            onOutput?()
        }
        if queue.isEmpty { finish() }
        return !queue.isEmpty
    }

    /// SwiftTerm draws new output with a timer, which macOS may let fire 50 ms late to save power. Only after input
    /// it draws without one, so this counts as input that types nothing. Input scrolls down to the cursor, though,
    /// so not while the user reads further up.
    private func drawSoon() {
        guard Attention.shared.level != .away else { return }
        if !terminal.canScroll || terminal.scrollPosition == 1 { terminal.send(data: []) }
    }

    private func finish() {
        guard let pendingEnd, end == nil, !isClosed else { return }
        end = pendingEnd
        resizeWork?.cancel()
        onEnd?(pendingEnd)
    }


    /// Dragging a divider changes the size many times; the program hears of the last one.
    func sizeChanged() {
        resizeWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated { self?.sendSize() }
        }
        resizeWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08, execute: work)
    }

    private func sendSize() {
        guard let termID, isRunning else { return }
        let size = gridSize
        if let sentSize, sentSize == size { return }
        sentSize = size
        client.post(TermResize(termID: termID, cols: size.cols, rows: size.rows))
    }


    func apply(_ new: TerminalStyle) {
        guard new != style else { return }
        if terminal.font != new.font { terminal.font = new.font }
        if new.colors != style?.colors {
            let colors = new.colors
            terminal.nativeForegroundColor = colors.text
            terminal.nativeBackgroundColor = colors.background
            terminal.caretColor = colors.text
            terminal.caretTextColor = colors.background
            terminal.selectedTextBackgroundColor = colors.selection
            terminal.selectedTextForegroundColor = colors.text
            terminal.installColors(colors.palette.map { rgb in
                SwiftTerm.Color(red8: UInt16(rgb >> 16 & 0xff), green8: UInt16(rgb >> 8 & 0xff), blue8: UInt16(rgb & 0xff))
            })
            terminal.needsDisplay = true
        }
        style = new
    }
}
