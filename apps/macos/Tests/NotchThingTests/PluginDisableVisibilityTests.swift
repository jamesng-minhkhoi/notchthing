import Foundation
import SwiftUI
import Testing
@testable import NotchThing

@Suite("PluginDisableVisibility", .serialized)
@MainActor
struct PluginDisableVisibilityTests {
    private func repoPluginsDir() -> URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("plugins")
    }

    private func withRestoredDefaults(_ body: () throws -> Void) rethrows {
        let keys = [
            "nt.musicEnabled",
            "nt.enabledPlugins",
            "nt.collapsedMode",
            "nt.pinnedLeftPluginId",
            "nt.pinnedRightPluginId",
            NotchSettingsKey.hudLayoutMode
        ]
        let defaults = UserDefaults.standard
        let snapshot = Dictionary(uniqueKeysWithValues: keys.map { ($0, defaults.object(forKey: $0)) })
        defer {
            for (key, value) in snapshot {
                if let value {
                    defaults.set(value, forKey: key)
                } else {
                    defaults.removeObject(forKey: key)
                }
            }
        }
        try body()
    }

    @Test("Disabling Music Stash excludes it from enabled tabs, effective tab, and fires callback")
    func disableMusicStashExcludesFromHUDTabs() throws {
        try withRestoredDefaults {
            let rt = PluginRuntimeCoordinator()
            _ = try rt.host.loadPlugin(from: repoPluginsDir().appendingPathComponent("focus-timer"), autoApprovePermissions: true)
            _ = try rt.host.loadPlugin(from: repoPluginsDir().appendingPathComponent("file-shelf"), autoApprovePermissions: true)

            rt.setPluginEnabled(PluginRuntimeCoordinator.musicPluginId, enabled: true)
            rt.activeTabId = PluginRuntimeCoordinator.musicPluginId
            #expect(rt.enabledTabIDs.contains(PluginRuntimeCoordinator.musicPluginId))

            var callbackValues: [Bool] = []
            rt.onMusicEnabledChanged = { callbackValues.append($0) }

            rt.setPluginEnabled(PluginRuntimeCoordinator.musicPluginId, enabled: false)

            #expect(rt.musicEnabled == false)
            #expect(rt.isPluginEnabled(PluginRuntimeCoordinator.musicPluginId) == false)
            #expect(callbackValues == [false])
            #expect(!rt.enabledTabIDs.contains(PluginRuntimeCoordinator.musicPluginId))
            #expect(rt.activeTabId != PluginRuntimeCoordinator.musicPluginId)

            for mode in ["studio", "single", "adaptive", "bento"] {
                let effective = rt.effectiveTabId(layoutMode: mode)
                #expect(effective != PluginRuntimeCoordinator.musicPluginId)
                #expect(!effective.isEmpty)
            }
        }
    }

    @Test("Effective tab resolves cleanly across 2+, 1, and 0 enabled plugins and never enters Overview in single mode")
    func effectiveTabAcrossCountsAndLayoutModes() throws {
        try withRestoredDefaults {
            let rt = PluginRuntimeCoordinator()
            rt.setPluginEnabled(PluginRuntimeCoordinator.musicPluginId, enabled: false)
            let focus = try rt.host.loadPlugin(from: repoPluginsDir().appendingPathComponent("focus-timer"), autoApprovePermissions: true)
            let shelf = try rt.host.loadPlugin(from: repoPluginsDir().appendingPathComponent("file-shelf"), autoApprovePermissions: true)

            rt.activeTabId = NotchPluginTabBar.overviewTabId
            #expect(rt.effectiveTabId(layoutMode: "studio") == NotchPluginTabBar.overviewTabId)
            #expect(rt.effectiveTabId(layoutMode: "adaptive") == NotchPluginTabBar.overviewTabId)
            #expect(rt.effectiveTabId(layoutMode: "bento") == NotchPluginTabBar.overviewTabId)
            #expect(rt.effectiveTabId(layoutMode: "single") == focus.id)

            // Disable active focus-timer -> only 1 plugin remains -> resolves directly to file-shelf everywhere
            rt.activeTabId = focus.id
            rt.setPluginEnabled(focus.id, enabled: false)
            #expect(!rt.isPluginEnabled(focus.id))
            for mode in ["studio", "single", "adaptive", "bento"] {
                #expect(rt.effectiveTabId(layoutMode: mode) == shelf.id)
            }

            // Disable last plugin -> 0 enabled -> resolves to ""
            rt.setPluginEnabled(shelf.id, enabled: false)
            #expect(rt.enabledTabIDs.isEmpty)
            for mode in ["studio", "single", "adaptive", "bento"] {
                #expect(rt.effectiveTabId(layoutMode: mode).isEmpty)
            }
        }
    }

    @Test("Disabling Music Stash routes drops to enabled drop plugins and disables Music Stash fallback")
    func dropRoutingWhenMusicDisabled() throws {
        try withRestoredDefaults {
            let rt = PluginRuntimeCoordinator()
            rt.setPluginEnabled(PluginRuntimeCoordinator.musicPluginId, enabled: false)
            let shelf = try rt.host.loadPlugin(from: repoPluginsDir().appendingPathComponent("file-shelf"), autoApprovePermissions: true)

            #expect(rt.hasDropTarget == true)
            let audioURL = URL(fileURLWithPath: "/tmp/song.mp3")
            #expect(rt.routeDropPluginName(url: audioURL) == shelf.name)

            let webURL = try #require(URL(string: "https://www.youtube.com/watch?v=dQw4w9WgXcQ"))
            #expect(rt.routeDropPluginName(url: webURL) == shelf.name)

            rt.setPluginEnabled(shelf.id, enabled: false)
            #expect(rt.hasDropTarget == false)
            #expect(rt.routeDropPluginName(url: audioURL) == nil)
            #expect(rt.routeDropPluginName(url: webURL) == nil)
            #expect(rt.routeClipboardPastePluginName(text: "hello") == nil)
        }
    }

    @Test("Disabling a pinned JS plugin clears collapsed slots, pins, and MCP tools")
    func disablingPinnedPluginClearsSlotsAndMCP() throws {
        try withRestoredDefaults {
            let rt = PluginRuntimeCoordinator()
            rt.setPluginEnabled(PluginRuntimeCoordinator.musicPluginId, enabled: false)
            let focus = try rt.host.loadPlugin(from: repoPluginsDir().appendingPathComponent("focus-timer"), autoApprovePermissions: true)

            _ = SettingsPinning.pin(focus.id, to: .right, in: rt.host)
            rt.host.dispatchAction(pluginId: focus.id, actionId: "toggle")
            #expect(rt.host.resolveCollapsedSlots() != nil)
            #expect(!rt.host.allMCPTools().isEmpty)

            rt.setPluginEnabled(focus.id, enabled: false)
            #expect(rt.host.resolveCollapsedSlots() == nil)
            #expect(rt.host.pinnedRightPluginId == nil)
            #expect(rt.host.allMCPTools().isEmpty)
        }
    }

    @Test("PlaybackEngine clearCurrentTrack clears track, mirror metadata, and HUD resolvedTitle hides music when disabled")
    func playbackClearAndHUDResolvedTitle() throws {
        try withRestoredDefaults {
            let engine = PlaybackEngine(enableSystemAdapters: false)
            let spURL = try #require(URL(string: "https://open.spotify.com/track/4uLU6hMCjMI75M1A2tKUQC"))
            engine.play(TrackRecord(title: "Track", artist: "Artist", source: .spotify, urlString: spURL.absoluteString))
            engine.clearCurrentTrack()
            #expect(engine.currentTrack == nil)
            #expect(engine.status == .stopped)

            engine.updateExternalMirror(title: "Mirrored Song", artist: "External", isExternalPlaying: true)
            #expect(engine.externalMirrorTitle == "Mirrored Song")
            engine.clearCurrentTrack()
            #expect(engine.externalMirrorTitle == nil)
            #expect(engine.externalMirrorArtist == nil)
            #expect(engine.status == .stopped)

            let rt = PluginRuntimeCoordinator()
            rt.setPluginEnabled(PluginRuntimeCoordinator.musicPluginId, enabled: false)
            engine.updateExternalMirror(title: "Stale Song", artist: "External", isExternalPlaying: true)

            let hud = NotchHUDView(
                windowState: NotchWindowState(),
                playback: engine,
                library: LibraryStore(storageURL: nil, isPro: true),
                pluginRuntime: rt,
                onOpenSpotlight: {},
                onOpenPluginStore: {},
                onDetachMiniPlayer: {},
                onHandleDroppedURLs: { _, _ in },
                onDropStarted: { _ in },
                onDropFailed: { _ in },
                onSwipeSkip: { _ in },
                onHoverChanged: { _ in },
                onCollapse: {},
                onDragEntered: {},
                onDragExited: {}
            )
            #expect(hud.resolvedTitle(fallback: "NotchThing") == "NotchThing")
        }
    }
}
