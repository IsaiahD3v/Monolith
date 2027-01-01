import AppKit
import MonolithKit

/// Opens the small panel for finding, and asks the core for its rows.
/// Only the newest question counts: an older one is cancelled, and its answer is never shown.
extension EditorViewController {
    /// Opens the small panel in place of one that may be there.
    func openPicker(_ placeholder: String, width: CGFloat = 600, text: String = "", _ setUp: (PickerPanel) -> Void) {
        guard let window = view.window, window.attachedSheet == nil else { return NSSound.beep() }
        picker?.dismiss()
        search?.cancel()
        let panel = PickerPanel(placeholder: placeholder, width: width)
        picker = panel
        setUp(panel)
        panel.open(over: window, text: text)
    }

    /// Asks the core and shows its answer in the panel, unless something newer was asked meanwhile.
    func ask<R: CoreRequest>(_ request: R, after wait: Duration = .zero, in panel: PickerPanel,
                                     _ show: @escaping @MainActor (R.Response) -> Void) {
        search?.cancel()
        search = Task { [client = model.client, weak panel] in
            do {
                if wait > .zero { try await Task.sleep(for: wait) }
                let answer = try await client.send(request)
                if !Task.isCancelled, let panel, panel.isVisible { show(answer) }
            } catch {
                if !Task.isCancelled, !(error is CancellationError) { panel?.show([], message: error.localizedDescription) }
            }
        }
    }
}
