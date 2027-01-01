import AppKit
import MonolithKit
import SwiftUI

/// What the pop-up shows.
struct InstallView: View {
    let offer: InstallOffer
    let install: () -> Void
    let notNow: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(offer.title).font(.system(size: 13, weight: .semibold))
            Text(offer.text).font(.system(size: 12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("Not Now", action: notNow).buttonBorderShape(.capsule)
                MainButton(title: offer.button, action: install)
            }
            .padding(.top, 4)
        }
        .padding(16)
        .frame(width: 300)
        .background(Theme.looks.reducedTransparency ? Color(nsColor: Theme.paneBackground) : .clear)
    }
}
