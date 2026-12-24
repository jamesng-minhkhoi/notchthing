import AppKit
import Testing
@testable import NotchThing

@Suite("SettingsWindow", .serialized)
@MainActor
struct SettingsWindowTests {
    private func reopened(from size: CGSize) throws -> (before: NSRect, after: NSRect, screen: NSRect) {
        let fixture = try HUDFixture(plugins: ["agent-monitor"], music: false)
        let win = SettingsAndLicenseView.makeWindow(SettingsAndLicenseView(pluginRuntime: fixture.runtime, updateManager: UpdateManager()))
        let screen = try #require(win.screen ?? NSScreen.main).visibleFrame
        // Restored from the saved frame, as on a real launch, under a name of its own.
        let name = "NotchThingSettingsTest"
        defer { NSWindow.removeFrame(usingName: name) }
        win.setFrame(NSRect(origin: CGPoint(x: screen.minX + 20, y: screen.minY), size: size), display: false)
        win.saveFrame(usingName: name)
        win.setFrame(NSRect(origin: .zero, size: SettingsAndLicenseView.minSize), display: false)
        #expect(win.setFrameUsingName(name))
        let before = win.frame
        SettingsAndLicenseView.resetIfFullHeight(win)
        return (before, win.frame, screen)
    }

    @Test("A window closed at full screen height reopens at the default size, centered")
    func fullHeightIsTemporary() throws {
        let height = try #require(NSScreen.main).visibleFrame.height
        guard height > SettingsAndLicenseView.defaultSize.height else { return }
        let result = try reopened(from: CGSize(width: 1074, height: height))
        #expect(result.before.height == height)
        #expect(result.after.size == SettingsAndLicenseView.defaultSize)
        #expect(abs(result.after.midX - result.screen.midX) <= 1)
    }

    @Test("A size the person picked is kept, in the same place")
    func ownSizeIsKept() throws {
        let height = (try #require(NSScreen.main).visibleFrame.height * 0.8).rounded()
        let result = try reopened(from: CGSize(width: 1100, height: max(height, SettingsAndLicenseView.minSize.height)))
        #expect(result.after == result.before)
    }
}
