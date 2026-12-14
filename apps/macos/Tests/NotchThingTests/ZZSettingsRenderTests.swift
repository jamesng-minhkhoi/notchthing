import AppKit
import SwiftUI
import Testing
@testable import NotchThing

@Suite("SettingsRender")
struct SettingsRenderTests {
    private func snap<V: View>(_ view: V, size: CGSize, _ name: String) async {
        guard let dir = ProcessInfo.processInfo.environment["NT_RENDER_DIR"] else { return }
        let win = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless], backing: .buffered, defer: false)
        win.appearance = NSAppearance(named: .darkAqua)
        let host = NSHostingView(rootView: view)
        host.frame = NSRect(origin: .zero, size: size)
        win.contentView = host
        win.orderFrontRegardless()
        try? await Task.sleep(for: .milliseconds(900))
        host.layoutSubtreeIfNeeded()
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return }
        host.cacheDisplay(in: host.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
        win.orderOut(nil)
    }

    @Test func renderSettings() async throws {
        guard ProcessInfo.processInfo.environment["NT_RENDER_DIR"] != nil else { return }
        // Real tiles so renders show the shipped logo, not the test runner's generic icon.
        let assets = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("assets")
        let fixture = FileManager.default.temporaryDirectory.appendingPathComponent("NTIcons.bundle/Contents/Resources")
        try? FileManager.default.createDirectory(at: fixture, withIntermediateDirectories: true)
        for name in ["AppIcon.icns", "app-icons/AppIcon-Dusk.icns", "app-icons/AppIcon-Pill.icns"] {
            let dst = fixture.appendingPathComponent(URL(fileURLWithPath: name).lastPathComponent)
            try? FileManager.default.removeItem(at: dst)
            try? FileManager.default.copyItem(at: assets.appendingPathComponent(name), to: dst)
        }
        if let bundle = Bundle(url: fixture.deletingLastPathComponent().deletingLastPathComponent()) { AppIconManager.resourceBundle = bundle }
        defer { AppIconManager.resourceBundle = .main }
        let rt = PluginRuntimeCoordinator()
        let um = UpdateManager()
        for p in ["focus-timer", "agent-monitor", "file-shelf"] {
            _ = try? rt.host.loadPlugin(from: URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
                .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("plugins").appendingPathComponent(p), autoApprovePermissions: true)
        }
        for c in SettingsCategory.allCases {
            let v = SettingsAndLicenseView(licenseManager: LicenseManager(), pluginRuntime: rt, updateManager: um, selectedCategory: c)
            await snap(v, size: SettingsAndLicenseView.defaultSize, "real-\(c.rawValue)")
        }
        for (name, size) in [("min", SettingsAndLicenseView.minSize), ("wide", CGSize(width: 1440, height: 860))] {
            let v = SettingsAndLicenseView(licenseManager: LicenseManager(), pluginRuntime: rt, updateManager: um, selectedCategory: .plugins)
            await snap(v, size: size, "size-\(name)")
        }
    }

    @Test("Settings window is resizable + minimizable and holds a new size")
    @MainActor func windowResizes() async {
        let view = SettingsAndLicenseView(licenseManager: LicenseManager(), pluginRuntime: PluginRuntimeCoordinator(), updateManager: UpdateManager())
        let win = SettingsAndLicenseView.makeWindow(view)
        #expect(win.styleMask.contains(.resizable))
        #expect(win.styleMask.contains(.miniaturizable))
        #expect(win.contentMinSize == SettingsAndLicenseView.minSize)
        // The notch panel takes key on hover-open; the first click back on Settings must still act.
        #expect(win.contentView?.acceptsFirstMouse(for: nil) == true)
        win.orderFrontRegardless()
        // CI runners have small virtual displays; AppKit clamps windows to the visible frame.
        let visible = (win.screen ?? NSScreen.main)?.visibleFrame.size ?? CGSize(width: 1400, height: 880)
        let chrome = win.frame.height - (win.contentView?.frame.height ?? 0)
        let large = CGSize(width: min(1400, visible.width).rounded(.down), height: min(880, visible.height - chrome).rounded(.down))
        for size in [large, CGSize(width: 960, height: 610)] {
            win.setContentSize(size)
            win.contentView?.layoutSubtreeIfNeeded()
            try? await Task.sleep(for: .milliseconds(300))
            win.contentView?.layoutSubtreeIfNeeded()
            #expect(win.contentView?.frame.size == size, "window snapped to \(String(describing: win.contentView?.frame.size)) after resizing to \(size)")
        }
        win.orderOut(nil)
    }
    @Test("Sidebar click switches the pane")
    @MainActor func sidebarClickSwitchesPane() async {
        guard let dir = ProcessInfo.processInfo.environment["NT_RENDER_DIR"] else { return }
        let view = SettingsAndLicenseView(licenseManager: LicenseManager(), pluginRuntime: PluginRuntimeCoordinator(), updateManager: UpdateManager())
        let win = SettingsAndLicenseView.makeWindow(view)
        win.orderFrontRegardless()
        win.makeKey()
        try? await Task.sleep(for: .milliseconds(800))
        func png(_ name: String) -> Data? {
            guard let host = win.contentView, let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return nil }
            host.cacheDisplay(in: host.bounds, to: rep)
            let data = rep.representation(using: .png, properties: [:])
            try? data?.write(to: URL(fileURLWithPath: dir).appendingPathComponent("click-\(name).png"))
            return data
        }
        let before = png("before")
        let h = win.contentView?.bounds.height ?? 660
        let pt = NSPoint(x: 70, y: h - 167) // "Behavior" row
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            if let e = NSEvent.mouseEvent(with: type, location: pt, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                          windowNumber: win.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1) {
                win.sendEvent(e)
            }
            try? await Task.sleep(for: .milliseconds(60))
        }
        try? await Task.sleep(for: .milliseconds(900))
        let after = png("after")
        print("CLICKTEST key=\(win.isKeyWindow) hit=\(String(describing: win.contentView?.hitTest(pt))) changed=\(before != after)")
        #expect(before != after, "sidebar click did not change the pane")
        win.orderOut(nil)
    }
}
