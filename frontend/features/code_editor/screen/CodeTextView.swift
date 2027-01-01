import AppKit
import MonolithKit

/// The system's text view, set up for code: nothing in it "improves" what the user types.
///
/// It uses TextKit 1 (an `NSLayoutManager` of our own), on purpose:
/// - Colours are the layout manager's temporary attributes. They change neither the text, its layout nor undo,
///   so colouring never slows typing. TextKit 2 has no reliable equal in `NSTextView`.
/// - With non-contiguous layout only the lines on screen are laid out, so a 5 MB file opens at once, and the
///   exact place of any line can be asked for, which line numbers need. TextKit 2 only estimates the
///   height of what is off screen, and its line places jump while scrolling.
final class CodeTextView: NSTextView {
    /// Text typed on the keyboard. True: it has been dealt with.
    var onTyped: ((String) -> Bool)?
    /// Pasted text. True: it has been dealt with.
    var onPaste: ((String) -> Bool)?
    /// The text to copy, or to cut, when there are several cursors. Nil: as usual.
    var onCopy: ((_ cut: Bool) -> String?)?
    /// The mouse button is up again after a click or a drag in the code. `before`: where the cursor was.
    var onClick: ((_ before: Int) -> Void)?
    /// A click with Option at an offset.
    var onOptionClick: ((Int) -> Void)?
    /// A click at a point of this view, before anything else. True: it has been dealt with.
    var onPlainClick: ((NSPoint) -> Bool)?
    /// Where the cursor is drawn at an offset.
    var caret: ((Int) -> NSRect?)?
    /// The page the text stands on. Nil: the text fills the pane.
    var sheet: Sheet? {
        didSet {
            guard sheet != oldValue else { return }
            textContainerInset = sheet?.inset ?? NSSize(width: 6, height: 14)
            invalidateTextContainerOrigin()
            needsDisplay = true
        }
    }
    /// The code got the focus.
    var onFocus: (() -> Void)?
    /// Draws on the page, under the text.
    var onDrawBehind: ((NSRect) -> Void)?
    /// Draws over the text.
    var onDraw: ((NSRect) -> Void)?
    /// A key such as an arrow is being carried out.
    private(set) var isInCommand = false
    /// A click with Command at an offset, or the second of two. True: it has been dealt with.
    var onCommandClick: ((_ offset: Int, _ count: Int) -> Bool)?
    /// Command is held and the pointer is at this offset. Nil: Command was let go, or the pointer isn't over text.
    var onCommandHover: ((Int?) -> Void)?

    var isCommandHeld: Bool { hoverArea != nil }
    private var hoverArea: NSTrackingArea?

    static func make() -> (CodeTextView, NSTextStorage) {
        let storage = NSTextStorage()
        let layout = NSLayoutManager()
        layout.allowsNonContiguousLayout = true
        let container = NSTextContainer(size: NSSize(width: 400, height: CGFloat.greatestFiniteMagnitude))
        layout.addTextContainer(container)
        storage.addLayoutManager(layout)
        let view = CodeTextView(frame: NSRect(x: 0, y: 0, width: 400, height: 400), textContainer: container)
        view.setUp()
        return (view, storage)
    }

    private func setUp() {
        isRichText = false
        importsGraphics = false
        allowsUndo = true
        usesFontPanel = false
        usesRuler = false
        usesInspectorBar = false
        usesFindBar = true
        isIncrementalSearchingEnabled = true

        isAutomaticQuoteSubstitutionEnabled = false
        isAutomaticDashSubstitutionEnabled = false
        isAutomaticTextReplacementEnabled = false
        isAutomaticSpellingCorrectionEnabled = false
        isAutomaticLinkDetectionEnabled = false
        isAutomaticDataDetectionEnabled = false
        isAutomaticTextCompletionEnabled = false
        isContinuousSpellCheckingEnabled = false
        isGrammarCheckingEnabled = false
        smartInsertDeleteEnabled = false
        enabledTextCheckingTypes = 0
        inlinePredictionType = .no
        mathExpressionCompletionType = .no
        writingToolsBehavior = .none

        textColor = Theme.text
        insertionPointColor = Theme.text
        textContainerInset = NSSize(width: 6, height: 14)
        setAccessibilityLabel("Code")
    }


    override func insertText(_ string: Any, replacementRange: NSRange) {
        // Text from an input method, or for a place of its own, is none of our business.
        if !hasMarkedText(), replacementRange.location == NSNotFound, selectedRanges.count == 1,
           let typed = string as? String, onTyped?(typed) == true { return }
        super.insertText(string, replacementRange: replacementRange)
    }

    override func paste(_ sender: Any?) {
        guard selectedRanges.count == 1, let text = NSPasteboard.general.string(forType: .string) else { return super.paste(sender) }
        if onPaste?(TextPlaces.plainLineEndings(text)) == true { return }
        breakUndoCoalescing()
        super.insertText(TextPlaces.plainLineEndings(text), replacementRange: selectedRange())
        breakUndoCoalescing()
        scrollRangeToVisible(selectedRange())
    }

    override func copy(_ sender: Any?) {
        if !putOnClipboard(onCopy?(false)) { super.copy(sender) }
    }

    override func cut(_ sender: Any?) {
        if !putOnClipboard(onCopy?(true)) { super.cut(sender) }
    }

    private func putOnClipboard(_ text: String?) -> Bool {
        guard let text else { return false }
        NSPasteboard.general.clearContents()
        return NSPasteboard.general.setString(text, forType: .string)
    }

    override func doCommand(by selector: Selector) {
        isInCommand = true
        super.doCommand(by: selector)
        isInCommand = false
    }

    /// The line numbers need room on the left, so the text isn't in the middle of its page.
    override var textContainerOrigin: NSPoint { sheet?.origin ?? super.textContainerOrigin }

    /// A page can be wider than the pane. Back at the start of a line, its left edge and the numbers show again.
    override func scrollRangeToVisible(_ range: NSRange) {
        super.scrollRangeToVisible(range)
        guard sheet != nil, let clip = enclosingScrollView?.contentView, clip.bounds.minX > 0, let caret = caret?(range.location),
              caret.minX < clip.bounds.minX + 40, caret.maxX < clip.bounds.width - 40 else { return }
        scroll(NSPoint(x: 0, y: clip.bounds.minY))
    }

    override func viewWillDraw() {
        super.viewWillDraw()
        FreeMemory.keepSmall(self)
    }

    override func draw(_ dirtyRect: NSRect) {
        onDrawBehind?(dirtyRect)
        super.draw(dirtyRect)
        onDraw?(dirtyRect)
    }

    override func becomeFirstResponder() -> Bool {
        let isFirst = super.becomeFirstResponder()
        if isFirst { onFocus?() }
        return isFirst
    }

    /// Escape would open the system's list of words.
    override func complete(_ sender: Any?) {}


    override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.command), let offset = offset(at: event.locationInWindow),
           onCommandClick?(offset, event.clickCount) == true { return }
        let keys = event.modifierFlags.intersection([.command, .shift, .option, .control])
        let point = convert(event.locationInWindow, from: nil)
        if keys == .option, let window, let onOptionClick {
            // A drag with Option selects a rectangle, which the system does. Only a click is ours.
            let next = window.nextEvent(matching: [.leftMouseUp, .leftMouseDragged])
            if let next, next.type == .leftMouseUp {
                window.makeFirstResponder(self)
                return onOptionClick(characterIndexForInsertion(at: point))
            }
            if let next { window.postEvent(next, atStart: true) }
        }
        if keys.isEmpty, onPlainClick?(point) == true { return }
        let before = selectedRange().location
        super.mouseDown(with: event) // comes back when the button is up
        if !keys.contains(.control) { onClick?(before) }
    }


    // The system's text view would insert their paths. The window opens them instead.

    override var acceptableDragTypes: [NSPasteboard.PasteboardType] { super.acceptableDragTypes + [.fileURL] }

    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
        guard FileDrop.hasFiles(sender) else { return super.draggingEntered(sender) }
        return theWindow?.draggingEntered?(sender) ?? []
    }

    override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation {
        guard FileDrop.hasFiles(sender) else { return super.draggingUpdated(sender) }
        return theWindow?.draggingUpdated?(sender) ?? []
    }

    override func draggingExited(_ sender: (any NSDraggingInfo)?) {
        super.draggingExited(sender)
        theWindow?.draggingExited?(sender)
    }

    override func prepareForDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        FileDrop.hasFiles(sender) || super.prepareForDragOperation(sender)
    }

    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        guard FileDrop.hasFiles(sender) else { return super.performDragOperation(sender) }
        return theWindow?.performDragOperation?(sender) ?? false
    }

    private var theWindow: (any NSDraggingDestination)? { window?.delegate as? any NSDraggingDestination }


    // While Command is held the pointer is followed, and only then.
    override func flagsChanged(with event: NSEvent) {
        super.flagsChanged(with: event)
        let isHeld = event.modifierFlags.intersection(.deviceIndependentFlagsMask).subtracting(.capsLock) == .command
        if isHeld, hoverArea == nil {
            let area = NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
                                      owner: self, userInfo: nil)
            addTrackingArea(area)
            hoverArea = area
            if let window { onCommandHover?(offset(at: window.mouseLocationOutsideOfEventStream)) }
        } else if !isHeld {
            stopHover()
        }
    }

    override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        guard hoverArea != nil else { return }
        // The key may have been let go while another app had the keyboard.
        if event.modifierFlags.contains(.command) { onCommandHover?(offset(at: event.locationInWindow)) } else { stopHover() }
    }

    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        if hoverArea != nil { onCommandHover?(nil) }
    }

    override func resignFirstResponder() -> Bool {
        stopHover()
        return super.resignFirstResponder()
    }

    private func stopHover() {
        guard let area = hoverArea else { return }
        removeTrackingArea(area)
        hoverArea = nil
        onCommandHover?(nil)
    }

    /// The offset of the character under a point of the window. Nil beside the text.
    private func offset(at point: NSPoint) -> Int? {
        guard let layoutManager, let textContainer else { return nil }
        let inView = convert(point, from: nil)
        guard visibleRect.contains(inView) else { return nil }
        let origin = textContainerOrigin
        let inText = NSPoint(x: inView.x - origin.x, y: inView.y - origin.y)
        let glyph = layoutManager.glyphIndex(for: inText, in: textContainer)
        guard glyph < layoutManager.numberOfGlyphs,
              layoutManager.boundingRect(forGlyphRange: NSRange(location: glyph, length: 1), in: textContainer).contains(inText)
        else { return nil }
        return layoutManager.characterIndexForGlyph(at: glyph)
    }
}
