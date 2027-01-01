import AppKit
import MonolithKit
import QuickLookUI

/// The small window with what is in a file. Text is shown here, whatever the file is called; macOS shows the rest,
/// such as pictures and PDFs.
@MainActor
final class LookWindow {
    private(set) var path: String?
    private var panel: NSPanel?
    private var loading: Task<Void, Never>?
    private static let size = NSSize(width: 520, height: 460)

    var isVisible: Bool { panel?.isVisible == true }

    func show(_ path: String, beside point: NSPoint, in main: NSWindow, _ settings: MonolithSettings) {
        guard path != self.path || !isVisible else { return }
        self.path = path
        loading?.cancel()
        loading = Task { [weak self] in
            let text = await Self.text(of: path)
            guard let self, !Task.isCancelled, self.path == path else { return }
            let panel = self.panel ?? makePanel()
            self.panel = panel
            panel.contentView = content(path, text, settings)
            place(panel, beside: point, main.screen ?? NSScreen.main)
            if !panel.isVisible {
                main.addChildWindow(panel, ordered: .above)
                panel.fadeIn()
            }
        }
    }

    func close() {
        path = nil
        loading?.cancel()
        guard let panel else { return }
        self.panel = nil // with everything in it
        panel.parent?.removeChildWindow(panel)
        panel.orderOut(nil)
    }

    private nonisolated static func text(of path: String) async -> String? {
        guard let file = FileHandle(forReadingAtPath: path) else { return nil }
        defer { try? file.close() }
        let data = (try? file.read(upToCount: PreviewText.mostBytes + 1)) ?? Data()
        return PreviewText.read(data.prefix(PreviewText.mostBytes), isCut: data.count > PreviewText.mostBytes)
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: NSRect(origin: .zero, size: Self.size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.isReleasedWhenClosed = false
        return panel
    }

    private func place(_ panel: NSPanel, beside point: NSPoint, _ screen: NSScreen?) {
        var origin = NSPoint(x: point.x, y: point.y - Self.size.height / 2)
        if let room = screen?.visibleFrame {
            origin.x = min(origin.x, room.maxX - Self.size.width - 8)
            origin.y = min(max(origin.y, room.minY + 8), room.maxY - Self.size.height - 8)
        }
        panel.setFrame(NSRect(origin: origin, size: Self.size), display: true)
    }

    private func content(_ path: String, _ text: String?, _ settings: MonolithSettings) -> NSView {
        let box = LookBox(frame: NSRect(origin: .zero, size: Self.size))
        let title = NSTextField(labelWithString: Paths.name(path))
        title.font = .systemFont(ofSize: 12, weight: .semibold)
        title.alignment = .center
        title.lineBreakMode = .byTruncatingMiddle
        title.frame = NSRect(x: 16, y: Self.size.height - 28, width: Self.size.width - 32, height: 18)
        box.addSubview(title)
        let area = NSRect(x: 1, y: 1, width: Self.size.width - 2, height: Self.size.height - 36)
        if let text {
            let scroll = NSTextView.scrollableTextView()
            scroll.frame = area
            scroll.drawsBackground = false
            if let view = scroll.documentView as? NSTextView {
                view.isEditable = false
                view.drawsBackground = false
                view.textContainerInset = NSSize(width: 12, height: 8)
                view.font = Theme.codeFont(settings)
                view.textColor = Theme.text
                view.string = text.isEmpty ? "This file is empty" : HiddenCharacters.shown(text)
            }
            box.addSubview(scroll)
        } else if let view = QLPreviewView(frame: area, style: .compact) {
            view.shouldCloseWithWindow = true
            view.previewItem = URL(fileURLWithPath: path) as NSURL
            box.addSubview(view)
        }
        return box
    }
}

/// The page it is shown on.
private final class LookBox: NSView {
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
    }

    required init?(coder: NSCoder) { fatalError("not used") }
    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        layer?.cornerRadius = 12
        layer?.masksToBounds = true
        layer?.backgroundColor = Theme.codeBackground.cgColor
        layer?.borderWidth = 0.5
        layer?.borderColor = NSColor.separatorColor.cgColor
    }
}
