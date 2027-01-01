import AppKit
import MonolithKit

/// One open document on screen: its text, line numbers and colours. Each keeps its own undo, cursor and
/// scroll position for as long as the document is open, also while another one is on show.
@MainActor
final class CodePane: NSView {
    let document: Document
    let textView: CodeTextView

    /// An unsaved change to the text, whoever made it.
    var onEdited: (() -> Void)?

    /// So many lines more, or fewer, after a line.
    var onLinesChanged: ((_ after: Int, _ by: Int) -> Void)?

    /// Holds the unsaved text in case of a crash.
    var journal: Journal?

    let storage: NSTextStorage // a text view doesn't keep its storage alive by itself
    let scrollView = CodeScrollView()
    /// The page, behind the text.
    let sheetView = SheetView()
    let numbers: LineNumberView

    /// The room for the numbers at the code's real size.
    var numbersWidth: CGFloat = 48

    /// The size the lines were made for.
    var zoom: CGFloat = 1

    /// While two fingers pinch. See features/page.
    var pinch: Pinch?
    var lastSeen = NSSize.zero
    var lastTop = CGFloat.infinity

    /// While a pane beside it slides: the width its lines are made for, so that this happens once and not for every
    /// frame. The page itself follows the pane.
    var roomAhead: CGFloat?
    /// While the terminal slides: the height the code keeps until the end, with its lower part covered. Text of another
    /// height is drawn anew, all of it, and macOS keeps many of the old pictures: 80 MB for one slide on a Retina screen.
    var heldHeight: CGFloat? {
        didSet {
            guard heldHeight != oldValue else { return }
            // Not `clipsToBounds`: then macOS knows what is covered, and draws the rest anew.
            layer?.mask = heldHeight == nil ? nil : CALayer()
            layer?.mask?.backgroundColor = .black
            // What the user types or selects meanwhile still shows.
            for view in [textView, numbers] as [NSView] {
                view.layerContentsRedrawPolicy = heldHeight == nil ? .duringViewResize : .onSetNeedsDisplay
            }
            placeParts()
        }
    }

    /// While it is out of sight: the first character that was seen, and how far below its top the seen part began.
    var left: (first: Int, below: CGFloat)?
    /// Out of sight for so long that it has no layout.
    var isResting = false

    var isFilling = false
    let undo = UndoManager()
    let settings: MonolithSettings
    var highlighter: Highlighter!
    var lines: LineIndex
    var pairs = AutoPairs()
    var unit: String
    var isApplying = false

    /// Where the text changed since the line numbers were last drawn.
    var firstChangedLine: Int?

    /// The line typed in last, and how high all its rows are.
    var typedLine = (line: 0, height: CGFloat(0))

    var lastHeight: CGFloat = 0
    var underlined: NSRange?

    /// Characters in the file that nobody can see, until the user has read about them.
    var unseen: HiddenCharacters.Found?

    /// Boxes for what is hidden or can't be read. See features/boxes.
    let shaper = LetterShaper()
    let boxNotes = BoxNotes()
    /// The switch in Settings as this pane last saw it.
    var hadBoxes = true
    /// The letters stand in the order they have in the file, whatever a hidden character says.
    var keepsOrder = false
    /// A change from the disk is being taken over.
    var isLoading = false
    /// The user has read that the file can't be changed here.
    var knowsLocked = false

    /// From one bracket to the other, and how much of its colour is there. See features/bracket_blocks.
    var block: NSRange?

    var findingBlock: Task<Void, Never>?

    /// Nil until something is folded. See features/folding.
    var folding: Folding?

    // Nil while there is one cursor. See features/more_cursors.
    var cursors: Cursors?

    var cursorView: CursorView?
    var extraSelections: [NSRange] = []
    var isSettingCursors = false

    /// What the text looks like now.
    var style: (font: NSFont, tabWidth: Int, isProse: Bool, looks: Looks)?

    init(file: FileRead.Response, model: AppModel) {
        document = Document(file, core: model.client)
        settings = model.settings
        (textView, storage) = CodeTextView.make()
        lines = LineIndex(file.text as NSString)
        unit = Language.indentUnit(file.text as NSString, language: file.language, width: model.settings.tabWidth)
        numbers = LineNumberView(textView: textView, scrollView: scrollView)
        super.init(frame: NSRect(x: 0, y: 0, width: 600, height: 400))

        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.contentView = SheetClipView()
        scrollView.documentView = textView
        scrollView.allowsMagnification = true
        scrollView.minMagnification = MonolithSettings.zooms.lowerBound
        scrollView.maxMagnification = MonolithSettings.zooms.upperBound
        numbers.lines = { [unowned self] in self.lines }
        addSubview(sheetView)
        addSubview(scrollView)
        addSubview(numbers) // over it, for the page

        storage.setAttributedString(NSAttributedString(string: file.text))
        if settings.showsBoxes { unseen = HiddenCharacters.find(in: file.text) }
        applyBackground()
        applyStyle()
        hadBoxes = settings.showsBoxes
        lookForBoxes(in: file.text)
        zoom = settings.shownZoom
        scrollView.magnification = zoom
        applyShape()
        textView.setSelectedRange(NSRange(location: 0, length: 0))
        storage.delegate = self
        textView.delegate = self
        textView.onTyped = { [unowned self] in self.typed($0) }
        textView.onPaste = { [unowned self] in self.pasteAtCursors($0) }
        textView.onCopy = { [unowned self] in self.copyAtCursors(cut: $0) }
        textView.onOptionClick = { [unowned self] in self.toggleCursor(at: $0) }
        textView.caret = { [unowned self] in self.caret($0) }
        textView.onDrawBehind = { [unowned self] in self.drawBlock(in: $0) }
        textView.onPlainClick = { [unowned self] in self.openFold(at: $0) }
        highlighter = Highlighter(client: model.client, layout: textView.layoutManager!,
                                  text: { [unowned self] in self.text }, lines: { [unowned self] in self.lines },
                                  visible: { [unowned self] in self.visibleRange })
        document.text = { [unowned self] in self.text }
        document.apply = { [unowned self] in self.load($0) }

        scrollView.contentView.postsBoundsChangedNotifications = true
        textView.postsFrameChangedNotifications = true
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(scrolled), name: NSView.boundsDidChangeNotification, object: scrollView.contentView)
        center.addObserver(self, selector: #selector(resized), name: NSView.frameDidChangeNotification, object: scrollView.contentView)
        center.addObserver(self, selector: #selector(textResized), name: NSView.frameDidChangeNotification, object: textView)
        scrollView.onPinch = { [unowned self] in self.pinched($0) }
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    /// The live text itself. `storage.string` would copy all of it, on every key.
    var text: NSString { storage.mutableString }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        placeParts()
    }
}
