import AppKit
import MonolithKit

/// Where the text and the line numbers stand, and how long a line may be.
extension CodePane {
    /// Where the text stands and how long its lines may be: on a page in the middle, or as wide as the pane.
    /// The page has its size at 100 % and is only shown larger or smaller, so pinching lays out nothing.
    func applyShape() {
        guard let container = textView.textContainer else { return }
        let looks = Theme.looks, huge = CGFloat.greatestFiniteMagnitude
        numbersWidth = numbers.width(lineCount: lines.lineCount)
        numbers.isOnSheet = looks.hasPage
        placeParts()
        let room = floor(roomAhead ?? scrollView.contentView.frame.width)
        var line: CGFloat
        if looks.hasPage {
            let sheet = Sheet(numbers: numbersWidth)
            line = lineWidth(on: sheet, room)
            textView.sheet = sheet
        } else {
            textView.sheet = nil
            line = floor(room / zoom) - 2 * textView.textContainerInset.width
        }
        line = max(line, Self.leastLine)
        textView.maxSize = NSSize(width: huge, height: huge)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = !looks.wrapsLines
        textView.autoresizingMask = []
        scrollView.hasHorizontalScroller = true
        container.widthTracksTextView = false
        let size = NSSize(width: looks.wrapsLines ? line : huge, height: huge)
        let isNew = container.size != size
        if isNew { container.size = size }
        textView.minSize.width = line + 2 * textView.textContainerInset.width
        fill(isNew: isNew)
    }

    private static let leastLine: CGFloat = 100

    /// How long a line may be on a page, in a pane with so much room.
    private func lineWidth(on sheet: Sheet, _ room: CGFloat) -> CGFloat {
        let letter = ("0" as NSString).size(withAttributes: [.font: Theme.codeFont(settings)]).width
        let most = floor(CGFloat(Looks.pageRoom(in: Double(room), textSize: settings.textSize)))
        let padding = textView.textContainer?.lineFragmentPadding ?? 0
        return max(Self.leastLine, min(ceil(letter * CGFloat(Sheet.columns)) + 2 * padding, most - sheet.sides))
    }

    /// The page as wide as the pane allows now, with the gap around it. The lines on it may still be shorter.
    private var pageWidth: CGFloat? {
        guard let sheet = textView.sheet else { return nil }
        guard roomAhead != nil else { return textView.frame.width }
        return max(textView.frame.width, lineWidth(on: sheet, floor(scrollView.contentView.frame.width)) + sheet.sides)
    }

    /// The page ends where the text does, or where the pane does if there is less text.
    private var pageHeight: CGFloat {
        let clip = scrollView.contentView
        guard heldHeight != nil, textView.frame.height <= clip.bounds.height + 1, let container = textView.textContainer else { return textView.frame.height }
        let text = (textView.layoutManager?.usedRect(for: container).height ?? 0) + 2 * textView.textContainerInset.height
        return max(bounds.height / scrollView.magnification, text)
    }

    /// A short text still fills the pane, so that a click below it reaches it.
    func fill(isNew: Bool = false) {
        // Moving the text tells of a move, which comes back here.
        guard !isFilling, let layout = textView.layoutManager, let container = textView.textContainer else { return }
        isFilling = true
        defer { isFilling = false }
        let clip = scrollView.contentView, inset = textView.textContainerInset.width
        lastSeen = clip.bounds.size
        let before = textView.minSize.height
        textView.minSize.height = lastSeen.height
        let least = textView.minSize
        // Only a short text that filled a larger window can have room left over, or one with new lines.
        let hasRoom = isNew || least.height < before && textView.frame.height <= before + 1
        if hasRoom, textView.frame.height > least.height, storage.length < 100_000 { textView.sizeToFit() }
        let width = textView.isHorizontallyResizable ? max(ceil(layout.usedRect(for: container).width) + 2 * inset, least.width) : least.width
        let size = NSSize(width: width, height: max(textView.frame.height, least.height))
        if size != textView.frame.size {
            textView.setFrameSize(size)
        }
        (clip as? SheetClipView)?.pageWidth = pageWidth
        let place = clip.constrainBoundsRect(clip.bounds).origin
        if abs(place.x - clip.bounds.minX) > 0.1 || abs(place.y - clip.bounds.minY) > 0.1 {
            clip.scroll(to: place)
            scrollView.reflectScrolledClipView(clip)
        }
        placeParts()
    }

    /// The numbers beside the code, or on its page.
    func placeParts() {
        let isOnSheet = numbers.isOnSheet, scale = scrollView.magnification
        let column = isOnSheet ? 0 : ceil(numbersWidth * zoom)
        let height = max(bounds.height, heldHeight ?? 0)
        let code = NSRect(x: column, y: bounds.height - height, width: max(0, bounds.width - column), height: height)
        if scrollView.frame != code { scrollView.frame = code }
        if let mask = layer?.mask {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            mask.frame = bounds
            CATransaction.commit()
        }
        numbers.scale = scale
        var place = NSRect(x: 0, y: code.minY, width: column, height: height)
        if isOnSheet {
            place.origin.x = convert(NSPoint(x: Sheet.gap, y: 0), from: textView).x
            place.size.width = numbersWidth * scale
            if sheetView.frame != code { sheetView.frame = code }
            let page = NSRect(x: 0, y: 0, width: pageWidth ?? 0, height: pageHeight).insetBy(dx: Sheet.gap, dy: Sheet.gap)
            sheetView.place(sheetView.convert(page, from: textView))
        }
        sheetView.isHidden = !isOnSheet
        if numbers.frame != place {
            if numbers.frame.size != place.size { numbers.needsDisplay = true }
            numbers.frame = place
        }
    }

    @objc func scrolled() {
        let seen = scrollView.contentView.bounds
        if seen.size != lastSeen { fill() } else { placeParts() }
        if scrollView.contentView.bounds.minY != lastTop {
            lastTop = scrollView.contentView.bounds.minY
            numbers.needsDisplay = true
        }
        if superview != nil { highlighter.scrolled() }
        if cursors != nil { cursorsMoved() }
    }

    @objc func resized() {
        if roomAhead == nil { applyShape() }
        scrolled()
    }

    /// The layout of a part further up became exact, or lines were added or removed.
    @objc func textResized() {
        let height = textView.frame.height
        guard height != lastHeight else { return }
        placeParts() // the lower edge of the page moved
        lastHeight = height
        numbers.needsDisplay = true
    }

    /// The characters on screen.
    var visibleRange: NSRange {
        guard let layout = textView.layoutManager, let container = textView.textContainer else { return NSRange(location: 0, length: 0) }
        let origin = textView.textContainerOrigin
        let area = textView.visibleRect.offsetBy(dx: -origin.x, dy: -origin.y)
        return layout.characterRange(forGlyphRange: layout.glyphRange(forBoundingRect: area, in: container), actualGlyphRange: nil)
    }
}
