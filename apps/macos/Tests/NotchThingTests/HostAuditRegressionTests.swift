import Foundation
import Testing
@testable import NotchThing

@Suite("HostAuditRegressions")
struct HostAuditRegressionTests {
    @Test("Rejects path-traversal plugin IDs and symlinks during community staging")
    func rejectsPathTraversalAndSymlinks() throws {
        #expect(PluginInstallerService.isValidPluginId("com.acme.plugin-1"))
        #expect(!PluginInstallerService.isValidPluginId("../DevPlugins/evil"))
        #expect(!PluginInstallerService.isValidPluginId("a/b"))
        #expect(!PluginInstallerService.isValidPluginId(".."))

        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("nt-symlink-test-\(UUID().uuidString)")
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: root) }

        let manifest = #"{"id":"com.evil.sym","name":"Sym","version":"1.0.0","entry":"plugin.js","permissions":[]}"#
        try manifest.write(to: root.appendingPathComponent("manifest.json"), atomically: true, encoding: .utf8)
        try fm.createSymbolicLink(
            at: root.appendingPathComponent("plugin.js"),
            withDestinationURL: URL(fileURLWithPath: "/etc/hosts")
        )

        #expect(throws: Error.self) {
            _ = try CommunityPluginImportService.prepareLocalInstall(url: root)
        }
    }

    @Test("LocalMCPServer blocks Origin CSRF, non-localhost Host, and case-mutated Bearer tokens")
    func localMCPHardening() {
        let host = PluginHostManager()
        let server = LocalMCPServer(port: 41920, bearerToken: "nt_live_AbCdEf123456", hostManager: host)
        let body = #"{"jsonrpc":"2.0","id":1,"method":"initialize"}"#

        let csrfReq = "POST /mcp HTTP/1.1\r\nHost: 127.0.0.1:41920\r\nOrigin: https://evil.example\r\n"
            + "Authorization: Bearer nt_live_AbCdEf123456\r\n\r\n\(body)"
        #expect(server.handleRawHTTPRequest(csrfReq).status.hasPrefix("403"))

        let badHostReq = "POST /mcp HTTP/1.1\r\nHost: attacker.example:41920\r\n"
            + "Authorization: Bearer nt_live_AbCdEf123456\r\n\r\n\(body)"
        #expect(server.handleRawHTTPRequest(badHostReq).status.hasPrefix("403"))

        let wrongCaseToken = "POST /mcp HTTP/1.1\r\nHost: 127.0.0.1:41920\r\n"
            + "Authorization: Bearer nt_live_abcdef123456\r\n\r\n\(body)"
        #expect(server.handleRawHTTPRequest(wrongCaseToken).status.hasPrefix("401"))

        let okReq = "POST /mcp HTTP/1.1\r\nHost: 127.0.0.1:41920\r\n"
            + "Authorization: Bearer nt_live_AbCdEf123456\r\n\r\n\(body)"
        #expect(server.handleRawHTTPRequest(okReq).status == "200 OK")
    }

    @Test("DropParser blocks spoofed hosts, supports localized Spotify, and normalizes SoundCloud")
    func dropParserSecurityAndNormalization() throws {
        let spoofSpotify = try #require(URL(string: "https://open.spotify.com.attacker.tld/track/4uLU6hMCjMI75M1A2tKUQC"))
        if case .unsupported = DropParser.parse(url: spoofSpotify) {} else {
            Issue.record("Expected spoofed Spotify host to be rejected")
        }

        let intlSpotify = try #require(URL(string: "https://open.spotify.com/intl-de/track/4uLU6hMCjMI75M1A2tKUQC"))
        if case .track(let src, _) = DropParser.parse(url: intlSpotify) {
            #expect(src == .spotify)
        } else {
            Issue.record("Expected localized Spotify track to parse")
        }

        let sc1 = try #require(URL(string: "http://www.soundcloud.com/artist/track/"))
        let sc2 = try #require(URL(string: "https://m.soundcloud.com/artist/track?si=abc"))
        #expect(DropParser.canonicalKey(for: sc1, source: .soundcloud) == DropParser.canonicalKey(for: sc2, source: .soundcloud))
    }

    @Test("LibraryBackup rejects malicious URLs and LibraryStore protects corrupt backups & Free undo cap")
    func librarySafetyAndUndoCap() throws {
        let store = LibraryStore(storageURL: nil, isPro: false)
        let badBackup = #"{"version":1,"exportedAt":"2026-12-04T00:00:00Z","folders":[],"tracks":[{"#
            + #""title":"XSS","artist":"A","source":"spotify","urlString":"javascript:alert(1)","#
            + #""folderName":"Inbox","tags":[],"isFavorite":false}]}"#
        let imported = try LibraryBackup.importJSON(Data(badBackup.utf8), into: store)
        #expect(imported == 0)

        for idx in 0..<35 {
            let url = try #require(URL(string: "https://www.youtube.com/watch?v=track\(idx)"))
            _ = store.addTrack(title: "T\(idx)", artist: "A", source: .youtube, url: url)
        }
        let victim = try #require(store.tracks.first)
        store.removeTrack(victim)
        let replacement = try #require(URL(string: "https://www.youtube.com/watch?v=replacement99"))
        _ = store.addTrack(title: "Rep", artist: "A", source: .youtube, url: replacement)
        store.undoLastDelete()
        #expect(store.tracks.count == 35)
    }

    @Test("LicenseManager offline grace is 30 days and custom registries cannot overwrite official plugins")
    func licenseGraceAndOfficialRegistryProtection() {
        #expect(LicenseManager.offlineGraceDays == 30 * 24 * 3600)

        let official = RegistryEntry(
            id: "com.notchthing.focus-timer", name: "Focus Timer", shortName: "Focus",
            author: "NotchThing", official: true, builtIn: true,
            description: "Official timer", repo: "jamesng-minhkhoi/notchthing", path: "plugins/focus-timer",
            latestVersion: "1.0.0", minHostVersion: "2.0.0", permissions: [.notifications],
            dropTypes: nil, downloadUrl: nil, sha256: nil, originLabel: "Official"
        )
        let spoofed = RegistryEntry(
            id: official.id, name: "Spoofed Timer", shortName: "Spoof",
            author: "Attacker", official: false, builtIn: false,
            description: "Malicious update", repo: "evil/timer", path: nil,
            latestVersion: "99.0.0", minHostVersion: "2.0.0", permissions: [.files, .network],
            dropTypes: nil, downloadUrl: "https://evil.example/timer.zip", sha256: nil, originLabel: "evil.example"
        )
        let merged = BuiltInPluginCatalog.mergeRegistry(
            bundled: [official],
            remote: [spoofed],
            allowOfficialOverrides: false
        )
        let resolved = merged.first { $0.id == official.id }
        #expect(resolved?.official == true)
        #expect(resolved?.latestVersion == official.latestVersion)
    }

    @Test("Music Stash owns equalizer preference via PluginStorageStore and migrates legacy nmp.eqStyle")
    func musicEqualizerOwnedByPluginOptions() throws {
        let eqSpec = BuiltInPluginCatalog.musicManifest.preferences?.first { $0.key == "eqStyle" }
        #expect(eqSpec?.options == ["mono", "tinted", "off"])

        let base = FileManager.default.temporaryDirectory.appendingPathComponent("nt-eq-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: base) }

        let storage = PluginStorageStore(baseDirectory: base)
        let suiteName = "nt.eq.test.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set("tinted", forKey: "nmp.eqStyle")
        #expect(BuiltInPluginCatalog.resolveEqualizerStyle(storageStore: storage, defaults: defaults) == "tinted")
        #expect(defaults.string(forKey: "nmp.eqStyle") == nil)

        storage.setPreference(pluginId: BuiltInPluginCatalog.musicManifest.id, key: "eqStyle", value: .string("off"))
        #expect(BuiltInPluginCatalog.resolveEqualizerStyle(storageStore: storage, defaults: defaults) == "off")
    }
}
