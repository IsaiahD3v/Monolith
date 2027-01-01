import AppKit
import MonolithKit

/// Calls a tab after the program that runs in it. Nothing looks while a terminal is quiet: a program that starts
/// or ends always makes some output, if only the shell's next prompt.
extension TerminalPanelViewController {
    private static let delay = 0.3

    /// There was output in a terminal. Looks a moment later, and again if more came right before that.
    func lookWhatRuns(in id: Int) {
        guard let session = sessions[id], session.kind == .shell else { return }
        guard Attention.shared.level != .away else { return Attention.shared.wait("tab \(id)") { [weak self] in self?.lookWhatRuns(in: id) } }
        session.lastOutput = ProcessInfo.processInfo.systemUptime
        guard !session.isLooking else { return }
        session.isLooking = true
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.delay) { [weak self, weak session] in
            MainActor.assumeIsolated {
                guard let self, let session else { return }
                session.isLooking = false
                guard self.sessions[id] === session else { return }
                if self.panel.runs(session.program, in: id) { self.showTabs() }
                if ProcessInfo.processInfo.systemUptime - session.lastOutput < Self.delay - 0.05 { self.lookWhatRuns(in: id) }
            }
        }
    }
}

extension TerminalSession {
    /// The program that runs in front in the shell. Nil: the shell waits for a command.
    var program: String? {
        guard kind == .shell, let leader = processInFront else { return nil }
        return ProgramName.of(Self.words(of: leader)) ?? Self.name(of: leader)
    }

    /// What a process was started with: the count, the path of the program, zeros, then each word with a zero.
    private static func words(of process: pid_t) -> [String] {
        var question = [CTL_KERN, KERN_PROCARGS2, process]
        var size = 0
        guard sysctl(&question, 3, nil, &size, nil, 0) == 0, size > 4 else { return [] }
        var bytes = [UInt8](repeating: 0, count: size)
        guard sysctl(&question, 3, &bytes, &size, nil, 0) == 0, size > 4 else { return [] }
        let count = Int(bytes[0]) | Int(bytes[1]) << 8 | Int(bytes[2]) << 16
        var rest = bytes[4..<size].drop { $0 != 0 }.drop { $0 == 0 }
        var words: [String] = []
        while words.count < min(count, 20), !rest.isEmpty {
            let word = rest.prefix { $0 != 0 }
            words.append(String(decoding: word, as: UTF8.self))
            rest = rest.dropFirst(word.count + 1)
        }
        return words
    }

    private static func name(of process: pid_t) -> String? {
        var name = [CChar](repeating: 0, count: 256)
        guard proc_name(process, &name, 256) > 0 else { return nil }
        return String(cString: name)
    }
}
