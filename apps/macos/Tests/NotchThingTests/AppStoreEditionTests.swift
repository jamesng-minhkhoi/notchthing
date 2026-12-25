import AppKit
import Foundation
import Testing
@testable import NotchThing

@Suite("Library import")
struct LibraryImportTests {
    private func folder() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("nt-import-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test("Copies the library, leaves plugin code behind, and keeps what was here")
    func roundTrip() throws {
        let fm = FileManager.default
        let old = try folder(), new = try folder()
        defer { try? fm.removeItem(at: old); try? fm.removeItem(at: new) }
        try Data("old songs".utf8).write(to: old.appendingPathComponent("library.json"))
        for name in ["PluginData", "Plugins"] {
            try fm.createDirectory(at: old.appendingPathComponent(name), withIntermediateDirectories: true)
            try Data("x".utf8).write(to: old.appendingPathComponent("\(name)/a.json"))
        }
        try Data("{}".utf8).write(to: old.appendingPathComponent("plugin-permissions.json"))
        try Data("new songs".utf8).write(to: new.appendingPathComponent("library.json"))

        try LibraryImport.stage(from: old, root: new)
        #expect(try String(contentsOf: new.appendingPathComponent("library.json"), encoding: .utf8) == "new songs")
        LibraryImport.finish(root: new)
        #expect(try String(contentsOf: new.appendingPathComponent("library.json"), encoding: .utf8) == "old songs")
        #expect(fm.fileExists(atPath: new.appendingPathComponent("PluginData/a.json").path))
        #expect(!fm.fileExists(atPath: new.appendingPathComponent("Plugins").path))
        #expect(!fm.fileExists(atPath: new.appendingPathComponent("plugin-permissions.json").path))
        let kept = try #require(fm.contentsOfDirectory(atPath: new.path).first { $0.hasPrefix("Before import") })
        #expect(try String(contentsOf: new.appendingPathComponent("\(kept)/library.json"), encoding: .utf8) == "new songs")
        #expect(try String(contentsOf: old.appendingPathComponent("library.json"), encoding: .utf8) == "old songs")
        let before = try fm.contentsOfDirectory(atPath: new.path).sorted()
        LibraryImport.finish(root: new)
        #expect(try fm.contentsOfDirectory(atPath: new.path).sorted() == before)
    }

    @Test("Refuses a folder that isn't NotchThing's, and its own")
    func refuses() throws {
        let other = try folder(), root = try folder()
        defer { try? FileManager.default.removeItem(at: other); try? FileManager.default.removeItem(at: root) }
        #expect(throws: LibraryImport.Failure.self) { try LibraryImport.stage(from: other, root: root) }
        try Data("x".utf8).write(to: root.appendingPathComponent("library.json"))
        #expect(throws: LibraryImport.Failure.self) { try LibraryImport.stage(from: root, root: root) }
    }
}

@Suite("Community plugins", .serialized)
struct CommunityPluginLockTests {
    /// The same plugin on disk loads in the website edition and never in the App Store one.
    @Test func outsidePluginsFollowTheEdition() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("nt-lock-\(UUID().uuidString)")
        let key = "nt.enabledPlugins", before = UserDefaults.standard.object(forKey: key)
        defer { UserDefaults.standard.set(before, forKey: key); try? FileManager.default.removeItem(at: root) }
        let runtime = PluginRuntimeCoordinator(appSupportRootURL: root)
        for (folder, id) in [(runtime.pluginsDirectory, "com.example.outside"), (runtime.devPluginsDirectory, "com.example.dev")] {
            let dir = folder.appendingPathComponent(id)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try Data(#"{"id":"\#(id)","name":"X","shortName":"X","icon":"star","version":"1.0.0","minHostVersion":"1.0.0","author":"x","repository":"x","description":"x","entry":"plugin.js","permissions":[],"dropTypes":[]}"#.utf8).write(to: dir.appendingPathComponent("manifest.json"))
            try Data("definePlugin({ render: () => null });".utf8).write(to: dir.appendingPathComponent("plugin.js"))
        }
        runtime.setPluginEnabled("com.example.outside", enabled: true, approvedPermissions: [])
        runtime.reloadDevPlugins()
        let ids = Set(runtime.host.manifests.map(\.id))
        #expect(ids.contains("com.example.outside") == Edition.allowsCommunityPlugins)
        #expect(ids.contains("com.example.dev") == Edition.allowsCommunityPlugins)
    }
}

#if APPSTORE
/// Stands in for the App Store.
final class FakeStore {
    var ids: Set<String> = []
    var outcome: StylesStorefront.Outcome = .bought
    var offline = false
    private(set) var tell: AsyncStream<Void>.Continuation?

    var front: StylesStorefront {
        StylesStorefront(
            prices: { ids in
                if self.offline { throw URLError(.notConnectedToInternet) }
                return Dictionary(uniqueKeysWithValues: ids.map { ($0, $0 == StylesProduct.all ? "$8.99" : "$2.99") })
            },
            buy: { id in
                if self.offline { throw URLError(.notConnectedToInternet) }
                if self.outcome == .bought { self.ids.insert(id) }
                return self.outcome
            },
            owned: { self.ids }, restore: {}, changes: { AsyncStream { self.tell = $0 } }
        )
    }
}

extension StylesPurchases {
    static func stub(_ store: FakeStore = FakeStore(), owned: Set<String> = []) -> StylesPurchases {
        StylesPurchases(isForSale: true, store: store.front, owned: owned)
    }
    static var testUnlocked: StylesPurchases { stub(owned: [StylesProduct.all]) }
}

@Suite("App Store edition", .serialized)
struct AppStoreEditionTests {
    private func styles(_ store: FakeStore) throws -> StyleStore {
        let ready = FileManager.default.temporaryDirectory.appendingPathComponent("nt-ready-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: ready, withIntermediateDirectories: true)
        for id in ["test-one", "test-two"] {
            var spec = StyleSpec.blank
            spec.id = id
            spec.name = id
            try JSONEncoder().encode(spec).write(to: ready.appendingPathComponent("\(id).json"))
        }
        return StyleStore(
            readyMadeDirectory: ready, customDirectory: ready.appendingPathComponent("mine"), license: .stub(store), defaults: .temporary()
        )
    }

    @Test("Buying one style unlocks that one, and puts it on")
    func one() async throws {
        let store = try styles(FakeStore())
        store.choose("test-one")
        #expect(store.active.id == "standard" && store.preview?.id == "test-one")
        await store.buy(StylesProduct.id(for: "test-one"))
        #expect(store.active.id == "test-one" && store.preview == nil)
        store.choose("test-two")
        #expect(store.active.id == "test-one" && store.preview?.id == "test-two")
        let mine = try store.save(.blank)
        #expect(!store.mayWear(mine.id))
        await store.buy(StylesProduct.all)
        #expect(store.active.id == "test-two" && store.mayWear(mine.id))
    }

    @Test("A refund takes the style off without anyone reopening Settings")
    func refund() async throws {
        let shop = FakeStore()
        shop.ids = [StylesProduct.all]
        let store = try styles(shop)
        await store.license.refresh()
        store.choose("test-one")
        #expect(store.active.id == "test-one")
        shop.ids = []
        shop.tell?.yield()
        for _ in 0..<50 where store.active.id != "standard" { try await Task.sleep(for: .milliseconds(20)) }
        #expect(store.active.id == "standard" && store.selectedID == "test-one")
    }

    @Test("Cancelled, waiting and offline purchases unlock nothing")
    func notBought() async throws {
        let shop = FakeStore()
        let license = StylesPurchases.stub(shop)
        shop.outcome = .cancelled
        #expect(await license.buy(StylesProduct.all) == false)
        #expect(license.problem == nil)
        shop.outcome = .pending
        #expect(await license.buy(StylesProduct.all) == false)
        #expect(license.problem == .pending)
        shop.offline = true
        #expect(await license.buy(StylesProduct.all) == false)
        #expect(license.problem == .unreachable && !license.isUnlocked && !license.isWorking)
        await license.restore()
        #expect(license.problem == .nothingToRestore)
    }

    @Test("Product IDs hold only what Apple allows")
    func productIDs() {
        #expect(StylesProduct.id(for: "pocket-lcd") == "com.notchthing.app.styles.pocket_lcd")
    }

    @Test("The web never plays in a hidden player")
    func visiblePlayer() async throws {
        let playback = PlaybackEngine(enableSystemAdapters: false)
        defer { playback.stop() }
        let web = playback.ensureWebView()
        let panel = try #require(playback.webHostPanel)
        #expect(panel.isVisible && panel.alphaValue == 1 && web.superview === panel.contentView)
        #expect(web.frame.width >= 200 && web.frame.height >= 200)
        #expect(web.customUserAgent?.isEmpty ?? true)
        for view in panel.contentView?.subviews ?? [] where view !== web { #expect(!view.frame.intersects(web.frame)) }
        playback.closePlayerWindow()
        #expect(!panel.isVisible)
        _ = playback.ensureWebView()
        #expect(panel.isVisible)
        playback.teardownWebView()
        #expect(!panel.isVisible)
    }

    @Test("Pressing pause in the player pauses the app, but an old page can't")
    func playerReports() {
        let playback = PlaybackEngine(enableSystemAdapters: false)
        playback.play(TrackRecord(title: "T", artist: "A", source: .youtube, urlString: "https://youtu.be/HjdwKU5z8zk"))
        playback.playerReported(playing: false, token: playback.playbackGeneration - 1)
        #expect(playback.isPlaying)
        playback.playerReported(playing: false, token: playback.playbackGeneration)
        #expect(playback.status == .paused)
        playback.playerReported(playing: true, token: playback.playbackGeneration)
        #expect(playback.isPlaying)
    }

    @Test("A closed player stays closed")
    func closedStaysClosed() {
        let playback = PlaybackEngine(enableSystemAdapters: false)
        defer { playback.stop() }
        playback.play(TrackRecord(title: "T", artist: "A", source: .youtube, urlString: "https://youtu.be/HjdwKU5z8zk"))
        _ = playback.ensureWebView()
        playback.closePlayerWindow()
        playback.playerReported(playing: true, token: playback.playbackGeneration)
        #expect(playback.status == .paused && playback.webHostPanel?.isVisible == false)
    }

    @Test("Only plugins that ship with the app run")
    func plugins() async throws {
        #expect(!PluginRuntimeCoordinator.mayRun("com.example.other"))
        #expect(PluginRuntimeCoordinator.mayRun("com.notchthing.focus-timer"))
        let runtime = PluginRuntimeCoordinator(appSupportRootURL: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        await #expect(throws: PluginInstallError.self) { try await runtime.prepareDirectInstall(input: "owner/repo") }
        await runtime.refreshRegistry()
        #expect(runtime.registryEntries.allSatisfy { BuiltInPluginCatalog.isBundledOfficial(id: $0.id) || $0.id == PluginRuntimeCoordinator.musicPluginId })
    }

    @Test("The YouTube page takes only a video ID")
    func youTubePage() throws {
        #expect(YouTubePage.html(videoID: "');alert(1)", origin: "https://a.b") == nil)
        let page = try #require(YouTubePage.html(videoID: "HjdwKU5z8zk", origin: "https://com.notchthing.app"))
        #expect(page.contains("https://www.youtube.com/iframe_api"))
    }
}
#endif
