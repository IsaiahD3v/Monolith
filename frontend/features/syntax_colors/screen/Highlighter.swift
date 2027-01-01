import AppKit
import MonolithKit

/// Colours the text on screen with the core's `syntax.tokens`. `HighlightPlan` decides what to ask for.
///
/// Typing never waits: the letters are on screen first, and the answer colours them a moment later.
/// The lines being edited are asked for at once, what is off screen half a second after the last key.
/// Nothing runs while nothing changes.
@MainActor
final class Highlighter {
    private let client: CoreClient
    private let layout: NSLayoutManager
    private let text: () -> NSString
    private let lines: () -> LineIndex
    private let visible: () -> NSRange

    private var plan = HighlightPlan()
    private var language: String?
    private var request: Task<Void, Never>?
    private var pause: Task<Void, Never>?
    /// The part that may have colours in the layout manager.
    private var painted = NSRange(location: 0, length: 0)

    init(client: CoreClient, layout: NSLayoutManager, text: @escaping () -> NSString,
         lines: @escaping () -> LineIndex, visible: @escaping () -> NSRange) {
        self.client = client
        self.layout = layout
        self.text = text
        self.lines = lines
        self.visible = visible
    }

    /// The document is on show. Starts again when the language is another one.
    func start(language: String) {
        guard language != self.language else { return }
        stop()
        self.language = language
        ask(ahead: true)
    }

    /// The document isn't on show: let go of all colours.
    func stop() {
        language = nil
        request?.cancel()
        pause?.cancel()
        plan = HighlightPlan()
        clear(painted)
        painted = NSRange(location: 0, length: 0)
    }

    /// A new core is there.
    func restart() {
        guard language != nil else { return }
        request?.cancel()
        plan.restart()
        ask(ahead: true)
    }

    /// Bookkeeping for every change to the text. Called while the text storage is still busy with it,
    /// so it must not touch the layout manager.
    func replaced(_ old: NSRange, newLength: Int) {
        guard language != nil else { return }
        plan.replaced(old, newLength: newLength, text(), lines())
        if painted.end >= old.location {
            let start = min(painted.location, old.location)
            painted = NSRange(location: start, length: max(painted.end, old.end) + newLength - old.length - start)
        }
    }

    /// The text changed, and the text view is done with it.
    func textChanged() {
        guard language != nil else { return }
        request?.cancel()
        ask(ahead: false)
        pause?.cancel()
        pause = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            if !Task.isCancelled { self?.ask(ahead: true) }
        }
    }

    func scrolled() { ask(ahead: true) }

    private func ask(ahead: Bool) {
        guard let language, let next = plan.next(visible: visible(), ahead: ahead, text(), lines()) else { return }
        let slice = SyntaxTokens(language: language, text: text().substring(with: next.range))
        let client = self.client
        request = Task { [weak self] in
            do {
                let answer = try await client.send(slice)
                self?.take(next, answer.tokens, ahead)
            } catch is CancellationError {
                // The text has changed, and a newer request is on its way.
            } catch {
                self?.failed(next)
            }
        }
    }

    private func take(_ request: HighlightPlan.Request, _ tokens: [Int], _ ahead: Bool) {
        guard let range = plan.receive(request, tokens, text(), lines()) else { return }
        paint(range)
        ask(ahead: ahead)
    }

    private func failed(_ request: HighlightPlan.Request) {
        plan.failed(request, text(), lines())
    }

    private func paint(_ range: NSRange) {
        clear(range)
        plan.forEachToken(in: range) { token, number in
            // Operators and brackets keep the colour of the text: fewer colours, a calmer page.
            guard let kind = TokenKind(rawValue: number), kind != .operator, kind != .punctuation else { return }
            layout.addTemporaryAttribute(.foregroundColor, value: Theme.syntax(kind),
                                         forCharacterRange: NSIntersectionRange(token, range))
        }
        // Parts far away lose their colours, so that scrolling through a large file doesn't collect them all.
        let all = painted.length == 0 ? range : NSUnionRange(painted, range)
        let near = plan.window.length == 0 ? range : NSUnionRange(plan.window, range)
        if all.location < near.location { clear(NSRange(location: all.location, length: near.location - all.location)) }
        if all.end > near.end { clear(NSRange(location: near.end, length: all.end - near.end)) }
        painted = near
    }

    private func clear(_ range: NSRange) {
        let range = NSIntersectionRange(range, NSRange(location: 0, length: text().length))
        if range.length > 0 { layout.removeTemporaryAttribute(.foregroundColor, forCharacterRange: range) }
    }
}
