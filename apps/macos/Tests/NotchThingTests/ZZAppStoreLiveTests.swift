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

    /// Closing before the page has loaded must not leave it playing unseen, or bring the window back.
    @Test(arguments: [0, 500, 1500]) func closingWhileLoading(_ delay: Int) async throws {
        guard env["NT_LIVE_WEB"] == "1" else { return }
        let songs = [(TrackSource.youtube, "https://www.youtube.com/watch?v=HjdwKU5z8zk"), (.soundcloud, "https://soundcloud.com/forss/flickermood")]
        for (source, link) in songs {
            let engine = PlaybackEngine(enableSystemAdapters: true)
            defer { engine.stop() }
            engine.play(TrackRecord(title: "T", artist: "A", source: source, urlString: link))
            try await Task.sleep(for: .milliseconds(delay))
            engine.closePlayerWindow()
            try await Task.sleep(for: .seconds(7))
            #expect(engine.status == .paused && engine.webHostPanel?.isVisible == false, "\(source) \(delay)")
            let state = try await engine.webView?.evaluateJavaScript("[ntMedia.paused, ntMedia.currentTime<1.6].join()") as? String
            #expect(state == "true,true", "\(source) \(delay)")
        }
    }
}
#else
import Foundation
import Testing
@testable import NotchThing

/// Real, muted songs in the website edition (`NT_LIVE_WEB=1`).
@Suite("WebsiteLive", .serialized)
struct WebsiteLiveTests {
    @Test func realSongs() async throws {
        guard ProcessInfo.processInfo.environment["NT_LIVE_WEB"] == "1" else { return }
        let engine = PlaybackEngine(enableSystemAdapters: true)
        defer { engine.stop() }
        func wait(_ what: Comment, until done: () -> Bool) async throws {
            for _ in 0..<250 where !done() {
                engine.webView?.evaluateJavaScript("if(window.SC)SC.Widget('sc').setVolume(0);var v=document.querySelector('video');if(v)v.muted=true;", completionHandler: nil)
                try await Task.sleep(for: .milliseconds(100))
            }
            #expect(done(), what)
        }
        let songs = [(TrackSource.youtube, "https://www.youtube.com/watch?v=HjdwKU5z8zk"), (.soundcloud, "https://soundcloud.com/forss/flickermood")]
        for (source, link) in songs {
            engine.play(TrackRecord(title: "T", artist: "A", source: source, urlString: link))
            try await wait("\(source) plays") { engine.elapsedSeconds > 2 }
            engine.pause()
            try await Task.sleep(for: .seconds(1.5))
            #expect(engine.status == .paused)
            let from = engine.elapsedSeconds
            engine.resume()
            try await wait("\(source) carries on") { engine.elapsedSeconds > from + 2 }
        }
    }
}
#endif
