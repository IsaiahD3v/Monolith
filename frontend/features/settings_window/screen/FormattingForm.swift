// What the window for formatting shows.

import AppKit
import MonolithKit
import SwiftUI

@MainActor
final class FormattingForm: ObservableObject {
    @Published var formatsOnSave: Bool { didSet { settings.formatsOnSave = formatsOnSave } }
    @Published var tabWidth: Int { didSet { settings.tabWidth = tabWidth } }
    /// How tidying went.
    @Published var result = ""
    @Published var isBusy = false
    private let settings: MonolithSettings
    private let format: () async -> String

    init(_ settings: MonolithSettings, _ format: @escaping () async -> String) {
        self.settings = settings
        self.format = format
        formatsOnSave = settings.formatsOnSave
        tabWidth = settings.tabWidth
    }

    func formatNow() {
        isBusy = true
        Task {
            result = await format()
            isBusy = false
        }
    }
}

struct FormattingView: View {
    @ObservedObject var form: FormattingForm

    var body: some View {
        Form {
            Toggle(isOn: $form.formatsOnSave) {
                Text("Format when I save with ⌘S")
                Text("Autosave never changes your code")
            }
            Stepper("Tab width: \(form.tabWidth)", value: $form.tabWidth, in: MonolithSettings.tabWidths)
            HStack {
                Text(form.result.isEmpty ? "Uses the language’s own tool, if you have it" : form.result)
                    .font(.system(size: 11)).foregroundStyle(.secondary)
                Spacer()
                Button("Format Now") { form.formatNow() }.disabled(form.isBusy)
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize()
    }
}
