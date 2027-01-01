import Foundation

/// Back and Forward to where the user was, over all files. Two lists with a fixed room.
public struct JumpStack: Sendable {
    public static let room = 64
    /// Places closer together than this are the same one.
    public static let nearLines = 10

    private var back: [Place] = []
    private var forward: [Place] = []

    public init() {}

    public var canGoBack: Bool { !back.isEmpty }
    public var canGoForward: Bool { !forward.isEmpty }

    /// The user leaves `place` for somewhere else.
    public mutating func leave(_ place: Place) {
        forward.removeAll(keepingCapacity: true)
        Self.push(place, on: &back)
    }

    /// The place to go back to from `here`. Nil if there is none.
    public mutating func goBack(from here: Place?) -> Place? { Self.step(from: here, &back, &forward) }

    public mutating func goForward(from here: Place?) -> Place? { Self.step(from: here, &forward, &back) }

    private static func step(from here: Place?, _ from: inout [Place], _ to: inout [Place]) -> Place? {
        while let place = from.popLast() {
            if let here, isNear(place, here) { continue }
            if let here { push(here, on: &to) }
            return place
        }
        return nil
    }

    private static func push(_ place: Place, on list: inout [Place]) {
        if let last = list.last, isNear(last, place) { list.removeLast() }
        if list.capacity < room { list.reserveCapacity(room) }
        if list.count == room { list.removeFirst() }
        list.append(place)
    }

    public static func isNear(_ a: Place, _ b: Place) -> Bool { a.path == b.path && abs(a.line - b.line) <= nearLines }


    /// Lines were added (or removed: `delta` < 0) after `line`.
    public mutating func linesChanged(in path: String, after line: Int, by delta: Int) {
        change { if $0.path == path, $0.line > line { $0.line = max(line, $0.line + delta) } }
    }

    /// A file or folder was renamed or moved.
    public mutating func moved(from: String, to: String) {
        change { if Paths.isInside($0.path, from) { $0.path = to + $0.path.dropFirst(from.count) } }
    }

    public mutating func removed(_ path: String) {
        back.removeAll { Paths.isInside($0.path, path) }
        forward.removeAll { Paths.isInside($0.path, path) }
    }

    private mutating func change(_ body: (inout Place) -> Void) {
        for i in back.indices { body(&back[i]) }
        for i in forward.indices { body(&forward[i]) }
    }
}
