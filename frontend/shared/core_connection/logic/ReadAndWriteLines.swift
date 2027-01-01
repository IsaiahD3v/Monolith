import Foundation

/// Turns requests into lines for the core, and its lines into answers and events.
extension CoreClient {
    private struct RequestLine<P: Encodable>: Encodable { let id: Int; let method: String; let params: P }
    struct EventLine<P: Decodable>: Decodable { let params: P }
    private struct AnswerLine<R: Decodable>: Decodable { let result: R?; let error: CoreError? }
    private struct Head: Decodable { let id: Int?; let event: String? }

    static func encode<R: CoreRequest>(id: Int, _ request: R) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        var line = try encoder.encode(RequestLine(id: id, method: R.method, params: request))
        line.append(10)
        if line.count > maxLine { throw CoreError(.tooLarge, "This is too large for Monolith.") }
        return line
    }

    static func decode<R: CoreRequest>(_ type: R.Type, _ line: Data) throws -> R.Response {
        let answer: AnswerLine<R.Response>
        do {
            answer = try JSONDecoder().decode(AnswerLine<R.Response>.self, from: line)
        } catch {
            throw CoreError(.badReply, "monolith-core gave an answer to \(R.method) that Monolith can’t read.")
        }
        if let error = answer.error { throw error }
        guard let result = answer.result else {
            throw CoreError(.badReply, "monolith-core gave an empty answer to \(R.method).")
        }
        return result
    }

    func received(_ line: Data, on source: Connection) {
        let head: Head
        if let id = Self.quickID(line) {
            head = Head(id: id, event: nil)
        } else if let parsed = try? JSONDecoder().decode(Head.self, from: line) {
            head = parsed
        } else {
            return
        }
        guard locked({ source === connection }) else { return }
        if let id = head.id {
            settle(id, .success(line))
        } else if let name = head.event {
            emit(name, line: line)
        }
    }

    /// The id of a line that starts with `{"id":123`, without parsing the rest, so that a huge file.read
    /// answer doesn't hold up terminal output behind it.
    static func quickID(_ line: Data) -> Int? {
        let prefix = Data(#"{"id":"#.utf8)
        guard line.starts(with: prefix) else { return nil }
        var id = 0
        var digits = 0
        for byte in line.dropFirst(prefix.count).prefix(17) {
            guard byte >= 48, byte <= 57 else { break }
            id = id * 10 + Int(byte - 48)
            digits += 1
        }
        return (1...16).contains(digits) ? id : nil
    }

    func emit(_ name: String, line: Data) {
        let list = locked { handlers[name] ?? [] }
        for handler in list { handler(line) }
    }
}
