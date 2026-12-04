import AppKit
import SwiftUI

/// Two-finger trackpad swipes arrive as phased `.scrollWheel` events, which SwiftUI's `DragGesture`
/// never sees on macOS. This routes horizontal swipes over the hovered view to SwiftUI callbacks.
@MainActor
final class TrackpadSwipeMonitor {
    var enabled = true
    var isHovering = false
    var onChange: (CGFloat) -> Void = { _ in }
    var onEnd: (CGFloat) -> Void = { _ in }

    private var token: Any?
    private var tracking = false
    private var horizontal: Bool?
    private var dx: CGFloat = 0
    private var dy: CGFloat = 0

    func start() {
        guard token == nil else { return }
        token = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            guard let self else { return event }
            return self.handle(event) ? nil : event
        }
    }

    func stop() {
        if let token { NSEvent.removeMonitor(token) }
        token = nil
        reset()
    }

    /// Returns `true` when the event was consumed as part of a horizontal swipe.
    func handle(_ event: NSEvent) -> Bool {
        // Mouse wheels (no phase) and post-lift momentum never page: one swipe, one page.
        guard event.momentumPhase.isEmpty, !event.phase.isEmpty else { return false }
        if event.phase.contains(.began) {
            reset()
            tracking = enabled && isHovering
            return false
        }
        guard tracking else { return false }
        if event.phase.contains(.changed) {
            dx += event.scrollingDeltaX
            dy += event.scrollingDeltaY
            if horizontal == nil, hypot(dx, dy) > 4 {
                horizontal = abs(dx) > 1.5 * abs(dy)
            }
            guard horizontal == true else { return false }
            onChange(dx)
            return true
        }
        if event.phase.contains(.ended) || event.phase.contains(.cancelled) {
            let consumed = horizontal == true
            if consumed { onEnd(dx) }
            reset()
            return consumed
        }
        return false
    }

    private func reset() {
        tracking = false
        horizontal = nil
        dx = 0
        dy = 0
    }
}

private struct TrackpadSwipeModifier: ViewModifier {
    let enabled: Bool
    let onChange: (CGFloat) -> Void
    let onEnd: (CGFloat) -> Void
    @State private var monitor = TrackpadSwipeMonitor()

    func body(content: Content) -> some View {
        // Refresh callbacks each render so they never capture stale page counts.
        monitor.enabled = enabled
        monitor.onChange = onChange
        monitor.onEnd = onEnd
        return content
            .onHover { monitor.isHovering = $0 }
            .onAppear { monitor.start() }
            .onDisappear { monitor.stop() }
    }
}

extension View {
    /// Horizontal two-finger trackpad swipe. `onChange` receives the cumulative x translation
    /// (same sign as `DragGesture.translation.width`); `onEnd` fires once when the fingers lift.
    func trackpadSwipe(
        enabled: Bool = true,
        onChange: @escaping (CGFloat) -> Void = { _ in },
        onEnd: @escaping (CGFloat) -> Void
    ) -> some View {
        modifier(TrackpadSwipeModifier(enabled: enabled, onChange: onChange, onEnd: onEnd))
    }
}
