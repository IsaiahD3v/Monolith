import MonolithKit
import SwiftUI

/// The one thing to do next: blue, with round ends. There is at most one on show in a pane.
struct MainButton: View {
    let title: String
    var fillsWidth = false
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.appearsActive) private var appearsActive

    var body: some View {
        Button(action: action) {
            label.lineLimit(1).truncationMode(.middle).frame(maxWidth: fillsWidth ? .infinity : nil)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .tint(Color(nsColor: Theme.accent))
    }

    /// macOS takes the blue away in a window behind others, and from a button that can't be pressed.
    /// Then its own ink is the right one.
    @ViewBuilder private var label: some View {
        if isEnabled, appearsActive { Text(title).foregroundStyle(Color(nsColor: Theme.onAccent)) } else { Text(title) }
    }
}
