// The settings in the window.

import AppKit
import MonolithKit
import SwiftUI

/// What the window shows. Each change counts at once.
/// An `ObservableObject`, not `@State`: in newer SDKs that is a macro, which needs the whole of Xcode to build.
@MainActor
final class SettingsForm: ObservableObject {
    @Published var agentCommand: String { didSet { settings.customAgentCommand = agentCommand } }
    @Published var showsBoxes: Bool { didSet { settings.showsBoxes = showsBoxes } }
    @Published var encoding: Reading.Encoding { didSet { settings.encoding = encoding } }
    private let settings: MonolithSettings

    init(_ settings: MonolithSettings) {
        self.settings = settings
        agentCommand = settings.customAgentCommand
        showsBoxes = settings.showsBoxes
        encoding = settings.encoding
    }
}

struct SettingsView: View {
    @ObservedObject var form: SettingsForm

    var body: some View {
        Form {
            Section("Text") {
                Toggle(isOn: $form.showsBoxes) {
                    Text("Show hidden and unreadable characters as white boxes")
                    Text("Rest the pointer on a box to see why it is there")
                }
                Picker(selection: $form.encoding) {
                    Text("Unicode (UTF-8)").tag(Reading.Encoding.utf8)
                    Text("Unicode (UTF-16)").tag(Reading.Encoding.utf16)
                    Text("Western (Latin 1)").tag(Reading.Encoding.western)
                } label: {
                    Text("Encoding")
                    Text("For files that aren’t valid UTF-8. A file is saved in the encoding it had.")
                }
            }
            TextField("Custom agent", text: $form.agentCommand, prompt: Text("command and its arguments"))
            Text("Start it with Window > Coding Agent. Fonts and colors are behind the accessibility button in the toolbar.")
                .font(.system(size: 11)).foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize()
    }
}
