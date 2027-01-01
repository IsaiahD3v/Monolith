import AppKit
import MonolithKit

/// Replaces a text in the line, the file or the whole folder. Made when it is asked for the first time.
@MainActor
final class ReplacePanel: NSPanel, NSTextFieldDelegate {
    enum Scope: Int, CaseIterable {
        case line, file, folder
        var title: String {
            switch self {
            case .line: "This Line"
            case .file: "This File"
            case .folder: "Whole Folder"
            }
        }
    }

    struct Order {
        var find: String, replacement: String, scope: Scope, matchCase: Bool
    }

    var onReplace: ((Order) -> Void)?

    private let find = NSTextField()
    private let replacement = NSTextField()
    private let scope = NSPopUpButton()
    private let matchCase = NSButton(checkboxWithTitle: "Match case", target: nil, action: nil)
    private let note = NSTextField(labelWithString: "")
    private let button = NSButton(title: "Replace All", target: nil, action: nil)

    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 420, height: 180), styleMask: [.titled, .closable], backing: .buffered, defer: true)
        title = "Replace"
        isReleasedWhenClosed = false
        hidesOnDeactivate = true
        Scope.allCases.forEach { scope.addItem(withTitle: $0.title) }
        scope.selectItem(at: Scope.file.rawValue)
        scope.target = self
        scope.action = #selector(changed)
        matchCase.target = self
        matchCase.action = #selector(changed)
        find.delegate = self
        button.target = self
        button.action = #selector(replace)
        button.keyEquivalent = "\r"
        note.textColor = .secondaryLabelColor
        note.lineBreakMode = .byTruncatingTail
        note.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        note.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let options = NSStackView(views: [scope, matchCase])
        options.spacing = 12
        let end = NSStackView(views: [note, button])
        end.distribution = .fill
        let grid = NSGridView(views: [
            [NSTextField(labelWithString: "Find:"), find],
            [NSTextField(labelWithString: "Replace with:"), replacement],
            [NSTextField(labelWithString: "In:"), options],
            [NSGridCell.emptyContentView, end],
        ])
        grid.rowSpacing = 10
        grid.columnSpacing = 8
        grid.column(at: 0).xPlacement = .trailing
        grid.column(at: 1).xPlacement = .fill
        grid.rowAlignment = .firstBaseline
        grid.translatesAutoresizingMaskIntoConstraints = false
        let content = NSView()
        content.addSubview(grid)
        contentView = content
        NSLayoutConstraint.activate([
            grid.topAnchor.constraint(equalTo: content.topAnchor, constant: 16),
            grid.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            grid.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            grid.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -16),
            content.widthAnchor.constraint(equalToConstant: 420),
        ])
        initialFirstResponder = find
        changed()
    }

    /// `selected`: what is selected in the code, to begin with.
    func open(over window: NSWindow, selected: String?, hasFile: Bool, hasFolder: Bool) {
        if let selected { find.stringValue = selected }
        scope.autoenablesItems = false
        for item in Scope.allCases { scope.item(at: item.rawValue)?.isEnabled = item == .folder ? hasFolder : hasFile }
        if scope.selectedItem?.isEnabled != true { scope.selectItem(at: (hasFile ? Scope.file : .folder).rawValue) }
        changed()
        if !isVisible {
            layoutIfNeeded()
            setFrameOrigin(NSPoint(x: window.frame.midX - frame.width / 2, y: window.frame.midY))
        }
        makeKeyAndOrderFront(nil)
        makeFirstResponder(find)
    }

    func say(_ text: String) { note.stringValue = text }

    var isBusy = false { didSet { update(keepingNote: true) } }

    func controlTextDidChange(_ notification: Notification) { changed() }

    @objc private func changed() { update(keepingNote: false) }

    private func update(keepingNote: Bool) {
        if !keepingNote { note.stringValue = "" }
        button.isEnabled = !isBusy && !find.stringValue.isEmpty
        button.title = scope.indexOfSelectedItem == Scope.folder.rawValue ? "Replace…" : "Replace All"
    }

    @objc private func replace() {
        guard let scope = Scope(rawValue: scope.indexOfSelectedItem) else { return }
        onReplace?(Order(find: find.stringValue, replacement: replacement.stringValue, scope: scope, matchCase: matchCase.state == .on))
    }

    override func cancelOperation(_ sender: Any?) { close() }
}
