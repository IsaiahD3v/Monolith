import AppKit
import MonolithKit
import SwiftTerm

/// What SwiftTerm's view asks of a session: keys, links and the size.
/// The program in the terminal asks for some of it, and its output is not trusted.
extension TerminalSession: @preconcurrency TerminalViewDelegate {
    func sizeChanged(source: TerminalView, newCols: Int, newRows: Int) { sizeChanged() }

    func send(source: TerminalView, data: ArraySlice<UInt8>) {
        guard isRunning, !data.isEmpty else { return }
        if let termID {
            client.post(TermInput(termID: termID, data: Data(data)))
        } else {
            earlyInput.append(contentsOf: data)
        }
    }

    func requestOpenLink(source: TerminalView, link: String, params: [String: String]) {
        guard NSApp.currentEvent?.modifierFlags.contains(.command) == true,
              let url = WebLink.webURL(link) else { return }
        NSWorkspace.shared.open(url)
    }

    // OSC 52: a program can neither write nor read the clipboard.
    func clipboardCopy(source: TerminalView, content: Data) {}
    func clipboardRead(source: TerminalView) -> Data? { nil }

    func bell(source: TerminalView) {}
    func setTerminalTitle(source: TerminalView, title: String) {}
    func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {}
    func scrolled(source: TerminalView, position: Double) {}
    func iTermContent(source: TerminalView, content: ArraySlice<UInt8>) {}
    func rangeChanged(source: TerminalView, startY: Int, endY: Int) { onDraw?() }
}
