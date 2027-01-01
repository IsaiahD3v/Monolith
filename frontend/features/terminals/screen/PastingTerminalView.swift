import AppKit
import MonolithKit
import SwiftTerm

/// SwiftTerm's view, which pastes only text that can't pretend to be typed. See PasteText.
final class PastingTerminalView: TerminalView {
    override func viewWillDraw() {
        super.viewWillDraw()
        FreeMemory.keepSmall(self)
    }

    override func paste(_ sender: Any) {
        guard let text = NSPasteboard.general.string(forType: .string) else { return }
        let marked = getTerminal().bracketedPasteMode
        let safe = PasteText.safe(text)
        send(data: ArraySlice((marked ? EscapeSequences.bracketedPasteStart : []) + Array(safe.utf8) + (marked ? EscapeSequences.bracketedPasteEnd : [])))
    }
}
