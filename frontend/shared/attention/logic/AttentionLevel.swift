import Foundation

/// How much of Monolith may update by itself.
public enum AttentionLevel: Equatable, Sendable {
    /// Nothing of the app can be seen: hidden, in the Dock, behind other windows, or the screen is off. Nothing updates.
    case away
    /// It can be seen, but nobody touches it. Only the terminals, the cursor and files to read update.
    case looking
    /// The user types, clicks, scrolls or moves the pointer in it. Everything updates.
    case using

    /// So long after the last key, click or movement the user still counts as using it.
    public static let pause = 5.0

    /// `sinceTouch`: seconds since the last key, click or movement.
    public static func now(isSeen: Bool, isActive: Bool, sinceTouch: Double) -> AttentionLevel {
        guard isSeen else { return .away }
        return isActive && sinceTouch < pause ? .using : .looking
    }

    /// Whether an open file follows the disk now.
    public func follows(_ path: String) -> Bool {
        switch self {
        case .away: false
        case .looking: Self.isToRead(path)
        case .using: true
        }
    }

    private static let endings: Set<String> = ["json", "jsonl", "jsonc", "json5", "geojson", "txt", "text", "log", "md", "markdown", "mdown", "rst", "adoc"]

    /// JSON, text, and READMEs of any kind: what people leave open to watch.
    static func isToRead(_ path: String) -> Bool {
        let name = (path as NSString).lastPathComponent.lowercased()
        return endings.contains((name as NSString).pathExtension) || name.hasPrefix("readme") || name == "read.me"
    }
}
