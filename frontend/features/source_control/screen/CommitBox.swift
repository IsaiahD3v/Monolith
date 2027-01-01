import MonolithKit
import SwiftUI

/// A line that says what changed, and the button.
struct CommitBox: View {
    @ObservedObject var store: SourceStore
    let status: GitStatus.Response
    let isWide: Bool

    var body: some View {
        VStack(spacing: 8) {
            if let last = store.last {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    Text("Committed “\(last.title)”").lineLimit(1)
                    Spacer(minLength: 4)
                    Button("Undo") { store.undoCommit() }.controlSize(.small).disabled(store.isBusy).help("Takes the commit back. Your changes stay.")
                }
                .font(.system(size: 12))
            }
            if store.asksWho {
                who
            } else if !status.files.isEmpty || status.merging {
                TextField("What did you change?", text: $store.title).textFieldStyle(.roundedBorder)
                TextField("More about it (optional)", text: $store.text, axis: .vertical).textFieldStyle(.roundedBorder).lineLimit(2...5)
                button
            }
        }
        .padding(store.last == nil && status.files.isEmpty && !status.merging && !store.asksWho ? 0 : 12)
        .background(Color.primary.opacity(0.04))
    }

    @ViewBuilder private var button: some View {
        let title = Words.commitButton(files: store.chosen.count, branch: status.branch, merging: status.merging)
        let button = MainButton(title: title, fillsWidth: true) { store.makeCommit() }.controlSize(.large).disabled(!store.canCommit)
        // In the main window the keys belong to the code.
        if isWide { button.keyboardShortcut(.return, modifiers: .command).help("⌘Return") } else { button }
    }

    private var who: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Who are you?").font(.system(size: 13, weight: .semibold))
            Text("Git writes a name and an email into every commit. This is only asked once.")
                .font(.system(size: 11)).foregroundStyle(.quiet).fixedSize(horizontal: false, vertical: true)
            TextField("Name", text: $store.name).textFieldStyle(.roundedBorder)
            TextField("Email", text: $store.email).textFieldStyle(.roundedBorder)
            HStack {
                Button("Cancel") { store.asksWho = false }.buttonBorderShape(.capsule)
                Spacer()
                MainButton(title: "Save and Commit") { store.saveWho() }
                    .disabled(store.isBusy || store.name.isEmpty || !store.email.contains("@"))
            }
        }
    }
}
