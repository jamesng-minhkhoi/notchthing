import AppKit
import SwiftUI
import Testing
@testable import NotchThing

@Suite("HUDFit", .serialized)
@MainActor
struct HUDFitTests {
    private func scrollRoom(_ page: String, hardwareNotch: Bool) async throws -> CGFloat? {
        let fixture = try HUDFixture(music: false)
        // Enough rows to need scrolling: Pocket draws every item.
        if page == "file-shelf" { for i in 0..<12 { _ = fixture.runtime.routeTextDropPluginName("item \(i)", to: fixture.id(page)) } }
        fixture.state.isExpanded = true
        fixture.state.hasHardwareNotch = hardwareNotch
        if hardwareNotch { fixture.state.hardwareNotchHeight = 38 }
        fixture.runtime.activeTabId = fixture.id(page)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 800, height: 330), styleMask: [.borderless], backing: .buffered, defer: false)
        let host = NSHostingView(rootView: fixture.hud.frame(width: 800, height: 330, alignment: .top))
        window.contentView = host
        window.orderFrontRegardless()
        defer { window.orderOut(nil) }
        try await Task.sleep(for: .milliseconds(900))
        host.layoutSubtreeIfNeeded()
        // The tab strip scrolls sideways; the page is the tall one.
        func scrolls(_ view: NSView) -> [NSScrollView] { ((view as? NSScrollView).map { [$0] } ?? []) + view.subviews.flatMap(scrolls) }
        return scrolls(host).filter { $0.frame.height > 60 }.map { ($0.documentView?.frame.height ?? 0) - $0.contentView.bounds.height }.max()
    }

    @Test("A page taller than the panel scrolls instead of being cut off")
    func tallPageScrolls() async throws {
        for notch in [false, true] {
            #expect(try #require(await scrollRoom("file-shelf", hardwareNotch: notch)) > 5)
        }
    }

    @Test("A page that fits has nothing to scroll")
    func shortPageDoesNotScroll() async throws {
        #expect(try #require(await scrollRoom("focus-timer", hardwareNotch: true)) < 1)
    }

    @Test("Beside a real camera the wings are equal and only as wide as their content")
    func cameraWings() {
        func width(_ left: CGFloat, _ right: CGFloat) -> CGFloat {
            NSHostingView(rootView: CameraWings(gap: 198) { Color.red.frame(width: left, height: 10); Color.red.frame(width: right, height: 10) }).fittingSize.width
        }
        #expect(width(20, 60) == CGFloat(318))
        #expect(width(20, 20) == CGFloat(238))
        #expect(width(20, 900) == 198 + CameraWings.maxWing * 2)
    }

    @Test("Equalizer bars stay inside their 14 pt box")
    func equalizerBounds() {
        for bar in 0..<4 { for step in 0..<6 { #expect((4...14).contains(EqualizerLayerView.height(bar: bar, step: step))) } }
    }
}
