import AppKit
import Testing
@testable import NotchThing

@Suite("TrackpadSwipe")
@MainActor
struct TrackpadSwipeTests {
    /// Builds a phased, precise (trackpad) scroll event. Phase raw values follow `CGScrollPhase`.
    private func scroll(dx: Int32, dy: Int32 = 0, phase: Int64, momentum: Int64 = 0) -> NSEvent? {
        guard let cg = CGEvent(
            scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: dy, wheel2: dx, wheel3: 0
        ) else { return nil }
        cg.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
        cg.setIntegerValueField(.scrollWheelEventScrollPhase, value: phase)
        cg.setIntegerValueField(.scrollWheelEventMomentumPhase, value: momentum)
        return NSEvent(cgEvent: cg)
    }

    private let began: Int64 = 1, changed: Int64 = 2, ended: Int64 = 4

    private func makeMonitor(hovering: Bool = true) -> (TrackpadSwipeMonitor, Box) {
        let box = Box()
        let monitor = TrackpadSwipeMonitor()
        monitor.isHovering = hovering
        monitor.onChange = { box.changes.append($0) }
        monitor.onEnd = { box.ends.append($0) }
        return (monitor, box)
    }

    final class Box { var changes: [CGFloat] = []; var ends: [CGFloat] = [] }

    @Test("Horizontal two-finger swipe is consumed and reports cumulative translation once")
    func horizontalSwipe() throws {
        let (monitor, box) = makeMonitor()
        #expect(!monitor.handle(try #require(scroll(dx: 0, phase: began))))
        #expect(monitor.handle(try #require(scroll(dx: -30, phase: changed))))
        #expect(monitor.handle(try #require(scroll(dx: -40, phase: changed))))
        #expect(monitor.handle(try #require(scroll(dx: 0, phase: ended))))
        #expect(box.changes.last == -70)
        #expect(box.ends == [-70])
    }

    @Test("Vertical scrolls, momentum, mouse wheels and unhovered swipes pass through")
    func passThrough() throws {
        let (monitor, box) = makeMonitor()
        _ = monitor.handle(try #require(scroll(dx: 0, phase: began)))
        #expect(!monitor.handle(try #require(scroll(dx: 5, dy: 40, phase: changed))))
        #expect(!monitor.handle(try #require(scroll(dx: 0, phase: ended))))
        #expect(!monitor.handle(try #require(scroll(dx: -80, phase: 0, momentum: 2))))
        #expect(!monitor.handle(try #require(scroll(dx: -80, phase: 0))))

        let (away, awayBox) = makeMonitor(hovering: false)
        _ = away.handle(try #require(scroll(dx: 0, phase: began)))
        #expect(!away.handle(try #require(scroll(dx: -80, phase: changed))))
        #expect(box.ends.isEmpty && awayBox.ends.isEmpty)
    }

    @Test("Disabled setting ignores swipes")
    func disabled() throws {
        let (monitor, box) = makeMonitor()
        monitor.enabled = false
        _ = monitor.handle(try #require(scroll(dx: 0, phase: began)))
        #expect(!monitor.handle(try #require(scroll(dx: -80, phase: changed))))
        _ = monitor.handle(try #require(scroll(dx: 0, phase: ended)))
        #expect(box.ends.isEmpty)
    }
}
