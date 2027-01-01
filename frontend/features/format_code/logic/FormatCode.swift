import Foundation

/// Tidies code with the language's own tool.
@MainActor
public final class CodeFormatter {
    private let client: CoreClient

    public init(_ client: CoreClient) { self.client = client }

    /// Tidies the text. The change arrives as small edits in one step for undo, so the cursor stays where it was.
    /// Nil: there is no tool for this language, or the text can't be read by it, or it changed in the meantime.
    @discardableResult
    public func format(_ document: Document) async -> String? {
        let before = String(document.text())
        guard let answer = try? await client.send(FormatText(path: document.path, language: document.language, text: before)),
              answer.error == nil, document.text().isEqual(to: before) else { return nil }
        if let text = answer.text { document.apply(TextEdit.changes(from: before as NSString, to: text as NSString)) }
        return answer.tool
    }
}
