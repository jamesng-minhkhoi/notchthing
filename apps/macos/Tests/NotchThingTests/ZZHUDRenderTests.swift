import AppKit
import SwiftUI
import Testing
@testable import NotchThing

/// Writes one PNG per HUD state when `NT_RENDER_DIR` is set; skipped otherwise.
@Suite("HUDRender", .serialized)
@MainActor
struct HUDRenderTests {
    static let size = CGSize(width: 780, height: 330)

    static func png<V: View>(_ view: V, size: CGSize, settle: Int = 1300) async -> Data? {
        let win = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless], backing: .buffered, defer: false)
        win.appearance = NSAppearance(named: .darkAqua)
        let host = NSHostingView(rootView: view.frame(width: size.width, height: size.height, alignment: .top).background(Color(white: 0.32)))
        host.sizingOptions = []
        host.frame = NSRect(origin: .zero, size: size)
        win.contentView = host
        win.orderFrontRegardless()
        try? await Task.sleep(for: .milliseconds(settle))
        host.layoutSubtreeIfNeeded()
        if let shot = onScreen(win) {
            win.orderOut(nil)
            return NSBitmapImageRep(cgImage: shot).representation(using: .png, properties: [:])
        }
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return nil }
        host.cacheDisplay(in: host.bounds, to: rep)
        win.orderOut(nil)
        return rep.representation(using: .png, properties: [:])
    }

    /// What the window server really shows. `cacheDisplay` gets some SF Symbols wrong, so prefer this.
    private static func onScreen(_ win: NSWindow) -> CGImage? {
        typealias Capture = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage") else { return nil }
        // optionIncludingWindow, boundsIgnoreFraming | bestResolution
        return unsafeBitCast(symbol, to: Capture.self)(.null, 1 << 3, UInt32(win.windowNumber), 1 | 1 << 3)?.takeRetainedValue()
    }

    static func write(_ data: Data?, _ name: String) {
        guard let dir = ProcessInfo.processInfo.environment["NT_RENDER_DIR"] else { return }
        try? data?.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
    }

    @Test func renderReference() async throws {
        guard ProcessInfo.processInfo.environment["NT_RENDER_DIR"] != nil else { return }
        defer { UserDefaults.standard.removeObject(forKey: NotchSettingsKey.hudLayoutMode) }
        try await HUDScenes.each { name, fixture, layout in
            UserDefaults.standard.set(layout, forKey: NotchSettingsKey.hudLayoutMode)
            fixture.state.isExpanded = true
            Self.write(await Self.png(fixture.hud, size: Self.size), name)
        }
        let closed = try HUDFixture()
        closed.runtime.host.pinnedLeftPluginId = nil
        closed.runtime.host.pinnedRightPluginId = nil
        for style in ["notch", "pill"] {
            UserDefaults.standard.set(style, forKey: NotchSettingsKey.notchStyle)
            Self.write(await Self.png(closed.hud, size: CGSize(width: 780, height: 60)), "closed-\(style)")
        }
        UserDefaults.standard.removeObject(forKey: NotchSettingsKey.notchStyle)
    }

    /// Every HUD state in one style: `NT_STYLE` is a comma-separated list of ids from `NT_STYLES_DIR`.
    @Test func renderStyles() async throws {
        let env = ProcessInfo.processInfo.environment
        guard env["NT_RENDER_DIR"] != nil, let dir = env["NT_STYLES_DIR"], let wanted = env["NT_STYLE"] else { return }
        let suite = "nt-styles-\(UUID().uuidString)"
        let defaults = UserDefaults.temporary()
        defer { UserDefaults.standard.removeObject(forKey: NotchSettingsKey.hudLayoutMode) }
        let store = StyleStore(
            readyMadeDirectory: URL(fileURLWithPath: dir),
            customDirectory: FileManager.default.temporaryDirectory.appendingPathComponent(suite),
            license: .testUnlocked, defaults: defaults
        )
        for id in wanted.split(separator: ",").map(String.init) {
            store.select(id)
            #expect(store.active.id == id)
            try await HUDScenes.each { name, fixture, layout in
                UserDefaults.standard.set(layout, forKey: NotchSettingsKey.hudLayoutMode)
                fixture.state.isExpanded = true
                var hud = fixture.hud
                hud.styles = store
                Self.write(await Self.png(hud, size: Self.size, settle: 1100), "\(id)-\(name)")
            }
        }
    }
}
