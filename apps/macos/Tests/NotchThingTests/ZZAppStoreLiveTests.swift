#if APPSTORE
import AppKit
import SwiftUI
import Testing
@testable import NotchThing

/// Pictures of the App Store shop (`NT_RENDER_DIR`, `NT_STYLES_DIR`) and a real, muted song (`NT_LIVE_WEB=1`).
@Suite("AppStoreLive", .serialized)
struct AppStoreLiveTests {
    private let env = ProcessInfo.processInfo.environment

    @Test func renderShop() async throws {
        guard env["NT_RENDER_DIR"] != nil, let dir = env["NT_STYLES_DIR"] else { return }
        let runtime = PluginRuntimeCoordinator(appSupportRootURL: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        func shot(_ name: String, owned: Set<String> = [], offline: Bool = false, choose: String? = "porcelain", pane: SettingsCategory = .appearance) async {
            let shop = FakeStore()
            shop.ids = owned
            shop.offline = offline
            let styles = StyleStore(
                readyMadeDirectory: URL(fileURLWithPath: dir),
                customDirectory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString),
                license: .stub(shop, owned: owned), defaults: .temporary()
            )
            if let choose { styles.choose(choose) }
            let view = SettingsAndLicenseView(pluginRuntime: runtime, updateManager: UpdateManager(), styles: styles, selectedCategory: pane)
            HUDRenderTests.write(await HUDRenderTests.png(view, size: SettingsAndLicenseView.defaultSize, settle: 900), "store-\(name)")
        }
        await shot("locked", choose: nil)
        await shot("preview")
        await shot("one", owned: [StylesProduct.id(for: "porcelain")])
        await shot("all", owned: [StylesProduct.all])
        await shot("offline", offline: true)
        await shot("plugins", pane: .plugins)
        await shot("advanced", pane: .localMCP)
        await shot("updates", pane: .updates)
    }

    @Test func realSong() async throws {
        guard env["NT_LIVE_WEB"] == "1" else { return }
        let engine = PlaybackEngine(enableSystemAdapters: true)
        defer { engine.stop() }
        func js(_ code: String) { engine.webView?.evaluateJavaScript(code, completionHandler: nil) }
        func song(_ id: String) -> TrackRecord {
            TrackRecord(title: "a little reason to be happy", artist: "Sailence", source: .youtube, urlString: "https://www.youtube.com/watch?v=\(id)")
        }
        func wait(_ what: Comment, _ seconds: Int = 25, until done: () -> Bool) async throws {
            for _ in 0..<(seconds * 10) where !done() {
                js("if(window.ntMedia&&!ntMedia.muted) ntMedia.muted=true;")
                try await Task.sleep(for: .milliseconds(100))
            }
            #expect(done(), what)
        }
        engine.play(song("HjdwKU5z8zk"))
        try await wait("plays") { engine.elapsedSeconds > 2 }
        let panel = try #require(engine.webHostPanel)
        if env["NT_RENDER_DIR"] != nil, let shot = HUDRenderTests.onScreen(panel) {
            HUDRenderTests.write(NSBitmapImageRep(cgImage: shot).representation(using: .png, properties: [:]), "store-player")
        }
        #expect(panel.isVisible)
        // As if the person pressed pause, then play, in YouTube's own player.
        js("YT.get('player').pauseVideo()")
        try await wait("pausing in the player pauses the app") { engine.status == .paused }
        js("YT.get('player').playVideo()")
        try await wait("playing in the player plays the app") { engine.isPlaying }
        engine.closePlayerWindow()
        #expect(engine.status == .paused && !panel.isVisible)
        let stopped = engine.elapsedSeconds
        engine.resume()
        #expect(panel.isVisible)
        try await wait("carries on") { engine.elapsedSeconds > stopped + 1.5 }
        for _ in 0..<3 { engine.pause(); engine.resume() }
        let quick = engine.elapsedSeconds
        try await wait("a quick pause and play keeps playing") { engine.isPlaying && engine.elapsedSeconds > quick + 2 }
        engine.seek(to: 60)
        try await wait("seeks") { engine.elapsedSeconds > 61 }
        engine.play(song("dQw4w9WgXcQ"))
        try await wait("next song") { engine.elapsedSeconds > 1 && engine.durationSeconds < 300 }
        #expect(engine.isPlaying && panel.isVisible)
        engine.play(song("aaaaaaaaaaa"))
        try await wait("a missing video says so") { engine.errorMessage != nil }
        engine.stop()
        #expect(!panel.isVisible)
    }

    @Test func realSoundCloudSong() async throws {
        guard env["NT_LIVE_WEB"] == "1" else { return }
        let engine = PlaybackEngine(enableSystemAdapters: true)
        defer { engine.stop() }
        func wait(_ what: Comment, until done: () -> Bool) async throws {
            for _ in 0..<200 where !done() {
                engine.webView?.evaluateJavaScript("SC.Widget('sc').setVolume(0)", completionHandler: nil)
                try await Task.sleep(for: .milliseconds(100))
            }
            #expect(done(), what)
        }
        engine.play(TrackRecord(title: "Flickermood", artist: "Forss", source: .soundcloud, urlString: "https://soundcloud.com/forss/flickermood"))
        try await wait("plays") { engine.elapsedSeconds > 2 }
        engine.webView?.evaluateJavaScript("SC.Widget('sc').pause()", completionHandler: nil)
        try await wait("pausing in the player pauses the app") { engine.status == .paused }
        engine.resume()
        let from = engine.elapsedSeconds
        for _ in 0..<3 { engine.pause(); engine.resume() }
        try await wait("a quick pause and play keeps playing") { engine.isPlaying && engine.elapsedSeconds > from + 2 }
        if env["NT_RENDER_DIR"] != nil, let panel = engine.webHostPanel, let shot = HUDRenderTests.onScreen(panel) {
            HUDRenderTests.write(NSBitmapImageRep(cgImage: shot).representation(using: .png, properties: [:]), "store-soundcloud")
        }
    }
}
#endif
