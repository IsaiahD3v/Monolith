import AppKit
import MonolithKit

/// Knows whether the user is away, only looking, or using Monolith, and keeps what shouldn't update yet for later.
/// It costs nothing while nothing waits: nobody is asked until something changes.
@MainActor
final class Attention {
    static let shared = Attention()

    /// For the app's test of itself, which nobody touches.
    var fixed: AttentionLevel?
    private var later: [String: () -> Void] = [:]
    private var order: [String] = []
    private var monitor: Any?

    private init() {
        NotificationCenter.default.addObserver(self, selector: #selector(touched), name: NSApplication.didBecomeActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(seenOrNot), name: NSApplication.didChangeOcclusionStateNotification, object: nil)
    }

    var level: AttentionLevel {
        if let fixed { return fixed }
        let app = NSApplication.shared
        // Any kind of event, as `kCGAnyInputEventType`.
        let any = CGEventType(rawValue: ~0) ?? .mouseMoved
        return .now(isSeen: app.occlusionState.contains(.visible), isActive: app.isActive,
                    sinceTouch: CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: any))
    }

    /// Does it now if the user is using Monolith, or else once they touch it again. Asked twice under one name, it is
    /// done once, the last way.
    func whenUsed(_ name: String, _ work: @escaping () -> Void) {
        if level == .using { work() } else { wait(name, work) }
    }

    /// Keeps it until the user touches Monolith.
    func wait(_ name: String, _ work: @escaping () -> Void) {
        if later.updateValue(work, forKey: name) == nil { order.append(name) }
        guard monitor == nil else { return }
        // Also over a window in the background, where only scrolling arrives.
        let kinds: NSEvent.EventTypeMask = [.keyDown, .flagsChanged, .leftMouseDown, .rightMouseDown, .otherMouseDown, .mouseMoved,
                                            .mouseEntered, .leftMouseDragged, .scrollWheel, .magnify, .gesture]
        monitor = NSEvent.addLocalMonitorForEvents(matching: kinds) { [weak self] event in
            self?.touched()
            return event
        }
    }

    /// Does all that waited.
    @objc func touched() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        let work = order.compactMap { later[$0] }
        order = []
        later = [:]
        work.forEach { $0() }
    }

    /// On screen again: terminals and files to read come up to date at once, the rest waits for a touch.
    @objc func seenOrNot() {
        guard level != .away else { return }
        onSeen.forEach { $0() }
    }

    /// Called each time Monolith can be seen again.
    var onSeen: [() -> Void] = []
}
