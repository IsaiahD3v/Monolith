import AppKit
import MonolithKit
import SwiftUI

/// The pane behind the accessibility button: how Monolith looks, like the Format pane of Pages. Four simple switches, and
/// everything else only once Advanced is on.
@MainActor
final class LooksPaneViewController: NSViewController {
    private let form: LooksForm

    init(model: AppModel) {
        form = LooksForm(model)
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func loadView() {
        let list = NSHostingView(rootView: LooksView(form: form))
        list.sizingOptions = [] // the pane decides how wide it is
        view = list
    }

    /// The list of fonts is only made when somebody is about to see it.
    override func viewWillAppear() {
        super.viewWillAppear()
        form.appeared()
    }
}
