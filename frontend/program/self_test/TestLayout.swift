import AppKit
import MonolithKit

/// The panes: their order, and sliding in and out.
extension SnapshotRun {
    func order() {
        let places = [tree.view, editor.view, agent.view].map { $0.convert($0.bounds, to: nil).minX }
        check("tree, code, agent, from left to right", places == places.sorted() && Set(places).count == 3, "\(places)")
        let helper = model.client.processID.map { String($0) } ?? ""
        Task {
            let name = await tool("/bin/ps", ["-o", "ucomm=", "-p", helper]).trimmingCharacters(in: .whitespacesAndNewlines)
            check("the backend is called Monolith too", name == "Monolith", name)
        }
    }

    /// The core has opened all shells.
    var areShellsReady: Bool { !terminal.sessions.isEmpty && terminal.sessions.values.allSatisfy { $0.termID != nil } }

    /// Shows the terminal and says in which folder its shell is.
    func openShellFolder() async -> String {
        controller.perform(.toggleTerminal)
        await wait("a shell opens", found: { tabs.joined(separator: "; ") }) { isTerminalVisible && areShellsReady }
        guard let pid = try? await model.client.send(TermList()).terms.last?.pid else { return "" }
        let lines = await tool("/usr/sbin/lsof", ["-a", "-p", String(pid), "-d", "cwd", "-Fn"]).split(separator: "\n")
        return lines.first { $0.hasPrefix("n") }.map { String($0.dropFirst()) } ?? ""
    }

    /// The tree goes away and comes back, and its width is looked at on the way.
    func slides() async {
        guard let strip = tree.view.superview else { return }
        let full = strip.frame.width
        func watch() async -> [CGFloat] {
            var widths: [CGFloat] = []
            let end = ProcessInfo.processInfo.systemUptime + 0.7
            while ProcessInfo.processInfo.systemUptime < end {
                if widths.last != strip.frame.width { widths.append(strip.frame.width) }
                await pause(0.004)
            }
            return widths
        }
        controller.perform(.toggleTree)
        let away = await watch()
        check("the tree slides away", away.filter { $0 > 2 && $0 < full - 2 }.count >= 3 && !split.isVisible(.tree) && strip.isHiddenOrHasHiddenAncestor, "\(away)")
        controller.perform(.toggleTree)
        let back = await watch()
        check("and back, never the wrong way", back == back.sorted() && abs(strip.frame.width - full) <= 1, "\(back) of \(full)")
        say("info  widths on the way back: \(back.map { Int($0) })")
        model.settings.looks.reducedMotion = true
        controller.perform(.toggleTree)
        check("with reduced motion it is gone at once", strip.isHiddenOrHasHiddenAncestor)
        controller.perform(.toggleTree)
        check("and there at once", abs(strip.frame.width - full) <= 1, "\(strip.frame.width)")
        model.settings.looks.reducedMotion = false
    }
}
