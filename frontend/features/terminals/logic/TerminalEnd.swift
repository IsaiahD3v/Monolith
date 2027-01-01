import Foundation

/// How a program in a terminal ended.
public enum TerminalEnd: Equatable, Sendable {
    case code(Int)
    case signal(String)
    /// The core stopped, and its terminals with it.
    case lost

    /// Not for a program that was stopped on purpose.
    public var failed: Bool {
        switch self {
        case .code(let code): return code != 0
        case .signal(let signal): return !Self.stopping.contains(signal)
        case .lost: return true
        }
    }

    /// SIGINT, SIGKILL and SIGTERM, as the core names them.
    private static let stopping: Set<String> = ["2", "9", "15"]

    public var label: String {
        switch self {
        case .code(let code): return "exit \(code)"
        case .signal(let signal): return failed ? "signal \(signal)" : "stopped"
        case .lost: return "ended"
        }
    }
}
