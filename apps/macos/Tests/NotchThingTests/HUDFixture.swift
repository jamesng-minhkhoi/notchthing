import AppKit
import SwiftUI
@testable import NotchThing

/// Seeds the six built-in plugins with sample data so any test can render the real HUD.
/// Nothing here touches the person's notes, library, processes or saved plugin data.
@MainActor
struct HUDFixture {
    static let allPlugins = ["focus-timer", "agent-monitor", "habit-tracker", "quick-notes", "file-shelf", "world-clock"]
    static let repoRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    let runtime: PluginRuntimeCoordinator
    let playback = PlaybackEngine(enableSystemAdapters: false)
    let library = LibraryStore(storageURL: nil)
    let state = NotchWindowState()
    var ids: [String: String] = [:]

    init(plugins: [String] = allPlugins, music: Bool = true, seeded: Bool = true, broken: Bool = false) throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("nt-hud-\(UUID().uuidString)")
        runtime = PluginRuntimeCoordinator(appSupportRootURL: root)
        runtime.musicEnabled = music
        for name in plugins {
            let dir = root.appendingPathComponent("src-\(name)")
            try FileManager.default.copyItem(at: Self.repoRoot.appendingPathComponent("plugins/\(name)"), to: dir)
            let entry = dir.appendingPathComponent("plugin.js")
            var js = try String(contentsOf: entry, encoding: .utf8)
            if name == "quick-notes" {
                // Never ask the real Notes app for anything.
                js = "function __noSync() {}\n" + js.replacingOccurrences(of: "onMount: function (ctx) {\n    syncNotes(ctx, false);", with: "onMount: function (ctx) {\n    __noSync();")
                js = js.replacingOccurrences(of: "lastSyncAt: 0\n", with: "lastSyncAt: 1\n")
                if seeded { js = js.replacingOccurrences(of: "notes: [],\n    needsPermission", with: "notes: \(Self.notesJSON),\n    needsPermission") }
            }
            try js.write(to: entry, atomically: true, encoding: .utf8)
            let manifest = try JSONDecoder().decode(PluginManifest.self, from: Data(contentsOf: dir.appendingPathComponent("manifest.json")))
            ids[name] = manifest.id
            if seeded { seedStorage(name, id: manifest.id) }
            _ = try runtime.host.loadPlugin(from: dir, autoApprovePermissions: true)
        }
        if broken { try loadBroken(root) }
        if seeded {
            _ = runtime.host.dispatchProcessSnapshot([
                RunningProcessInfo(pid: 101, name: "claude", command: "claude", cpu: 14, cwd: "~/Projects/notchthing"),
                RunningProcessInfo(pid: 102, name: "codex", command: "codex", cpu: 0, cwd: "~/Projects/website"),
                RunningProcessInfo(pid: 103, name: "cursor-agent", command: "cursor-agent", cpu: 6, cwd: "~/Projects/api")
            ])
            _ = runtime.host.broadcastSystemEvent(name: "usage", payloadJSON: Self.usageJSON)
        }
        if music {
            let track = TrackRecord(title: "a little reason to be happy", artist: "Sailence", source: .local, urlString: "file:///none.mp3", durationSeconds: 214)
            playback.prime(track)
        }
    }

    func id(_ name: String) -> String { ids[name] ?? "" }

    func act(_ name: String, _ action: String, _ payload: String? = nil) {
        runtime.host.dispatchAction(pluginId: id(name), actionId: action, payloadJSON: payload)
    }

    var hud: NotchHUDView {
        NotchHUDView(
            windowState: state, playback: playback, library: library, pluginRuntime: runtime,
            onOpenSpotlight: {}, onOpenPluginStore: {}, onDetachMiniPlayer: {}, onHandleDroppedURLs: { _, _ in },
            onDropStarted: { _ in }, onDropFailed: { _ in }, onSwipeSkip: { _ in }, onHoverChanged: { _ in },
            onCollapse: {}, onDragEntered: {}, onDragExited: {}
        )
    }

    private mutating func loadBroken(_ root: URL) throws {
        let dir = root.appendingPathComponent("src-broken")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try """
        {"id":"com.test.broken","name":"Broken","shortName":"Broken","version":"1.0.0","author":"t","description":"t",
        "repository":"t/t","icon":"star","minHostVersion":"2.0.0","entry":"plugin.js","permissions":[]}
        """.write(to: dir.appendingPathComponent("manifest.json"), atomically: true, encoding: .utf8)
        try "definePlugin({ initialState: {}, renderExpanded() { throw new Error('Cannot read property of undefined'); } });"
            .write(to: dir.appendingPathComponent("plugin.js"), atomically: true, encoding: .utf8)
        ids["broken"] = "com.test.broken"
        _ = try runtime.host.loadPlugin(from: dir, autoApprovePermissions: true)
    }

    private func seedStorage(_ name: String, id: String) {
        if name == "habit-tracker" {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "yyyy-MM-dd"
            func habit(_ key: String, _ title: String, _ icon: String, _ color: String, skip: Int) -> AnyCodableValue {
                var history: [String: AnyCodableValue] = [:]
                for day in 0..<170 where day % skip != skip - 1 {
                    history[formatter.string(from: Date(timeIntervalSinceNow: -86_400 * Double(day)))] = .bool(true)
                }
                return .object(["id": .string(key), "name": .string(title), "icon": .string(icon), "color": .string(color), "history": .object(history)])
            }
            runtime.host.storageStore.setValue(pluginId: id, key: "habits", value: .array([
                habit("read", "Read 20 min", "book.fill", "green", skip: 5),
                habit("run", "Morning run", "figure.run", "amber", skip: 3),
                habit("meditate", "Meditate", "leaf.fill", "purple", skip: 4),
                habit("water", "Drink 2L water", "drop.fill", "blue", skip: 7)
            ]))
        }
        if name == "file-shelf" {
            func item(_ key: String, _ kind: String, _ title: String, _ sub: String, path: String? = nil, pinned: Bool = false) -> AnyCodableValue {
                var fields: [String: AnyCodableValue] = ["id": .string(key), "kind": .string(kind), "title": .string(title), "subtitle": .string(sub), "pinned": .bool(pinned)]
                if let path { fields["path"] = .string(path) }
                return .object(fields)
            }
            let icon = Self.repoRoot.appendingPathComponent("assets/AppIcon.icns").path
            runtime.host.storageStore.setValue(pluginId: id, key: "items", value: .array([
                item("a", "color", "#F2713C", "Color", pinned: true), item("b", "url", "/docs/plugins", "notchthing.app"),
                item("c", "code", "git switch -c feature", "Code"), item("d", "file", "AppIcon.icns", "File", path: icon),
                item("e", "text", "Call the printer about paper stock", "Text")
            ]))
        }
    }

    private static let notesJSON = """
    [{id:"1",title:"Launch checklist",snippet:"Notarize, appcast, release notes",timeLabel:"2m"},
     {id:"2",title:"Ideas for the notch",snippet:"Weather, transit, battery",timeLabel:"1h"},
     {id:"3",title:"Groceries",snippet:"",folder:"Notes",timeLabel:"Tue"},
     {id:"4",title:"A very long note title that has to be cut somewhere sensible",snippet:"Second line",timeLabel:"Mon"}]
    """

    private static var usageJSON: String {
        let counts = (0..<182).map { String(($0 * 7) % 11) }.joined(separator: ",")
        let now = Date().timeIntervalSince1970 * 1000
        let limits = "[{\"label\":\"5-hour\",\"percentUsed\":62,\"resetsAt\":\(now + 7_830_000),\"updatedAt\":\(now)},"
            + "{\"label\":\"Weekly\",\"percentUsed\":78,\"resetsAt\":\(now + 274_230_000),\"updatedAt\":\(now)}]"
        let labels = (0..<182).map { "\"Day \($0)\"" }.joined(separator: ",")
        return """
        [{"id":"claude","brand":"claude","agent":"Claude Code","plan":"Max 5x","email":"you@example.com","detail":"4 sessions today","sessionsToday":4,"streakDays":12,"sessionsLast30d":88,"dailyCounts":[\(counts)],"dailyLabels":[\(labels)],"limits":\(limits)},
         {"id":"codex","brand":"codex","agent":"Codex","plan":"Plus","email":"you@example.com","detail":"1 session today","sessionsToday":1,"streakDays":3,"sessionsLast30d":20,"limits":[]},
         {"id":"opencode","brand":"opencode","agent":"OpenCode","plan":"CLI","email":"Local CLI","detail":"Ready","sessionsToday":0,"streakDays":0,"sessionsLast30d":9,"limits":[]}]
        """
    }
}

/// Every HUD state worth looking at, driven the way a person would drive it.
@MainActor
enum HUDScenes {
    static func each(_ body: (String, HUDFixture, String) async -> Void) async throws {
        let first = try HUDFixture(plugins: ["focus-timer", "agent-monitor", "habit-tracker"])
        await body("overview-1", first, "studio")
        let second = try HUDFixture(plugins: ["quick-notes", "file-shelf", "world-clock"], music: false, broken: true)
        await body("overview-2", second, "studio")
        let bare = try HUDFixture(music: false, seeded: false)
        for name in ["world-clock", "habit-tracker"] { bare.runtime.host.unloadPlugin(id: bare.id(name)) }
        await body("overview-empty", bare, "studio")
        await body("overview-grid", first, "adaptive")

        let all = try HUDFixture(broken: true)
        func open(_ name: String) { all.runtime.activeTabId = all.id(name) }
        for name in HUDFixture.allPlugins + ["broken"] { open(name); await body("page-\(name)", all, "studio") }
        open("focus-timer"); all.act("focus-timer", "toggle"); await body("page-focus-timer-running", all, "studio"); all.act("focus-timer", "toggle")
        open("agent-monitor"); all.act("agent-monitor", "toggle_expand", #"{"id":"Claude Code"}"#); await body("page-agent-monitor-expanded", all, "studio")
        all.act("agent-monitor", "open_activity", #"{"brand":"claude"}"#); await body("page-agent-monitor-activity", all, "studio")
        for (name, plugin) in [("quick-notes", bare), ("file-shelf", bare), ("agent-monitor", bare)] {
            plugin.runtime.activeTabId = plugin.id(name)
            await body("page-\(name)-empty", plugin, "studio")
        }
        for mode in ["list", "hero"] {
            let habit = try HUDFixture(plugins: ["habit-tracker"], music: false)
            habit.act("habit-tracker", "set_mode", #"{"mode":"\#(mode)"}"#)
            habit.runtime.activeTabId = habit.id("habit-tracker")
            await body("page-habit-tracker-\(mode)", habit, "studio")
        }

        all.runtime.activeTabId = PluginRuntimeCoordinator.musicPluginId
        for sub in [HUDSubView.player, .output] {
            all.playback.setSubView(sub)
            await body("music-\(sub)", all, "studio")
        }
        all.playback.setSubView(.player)
        for kind in [NotchToastKind.success, .error] {
            all.state.toastKind = kind
            all.state.toastMessage = kind == .error ? "Can't stash this item" : "Focus complete"
            all.state.toastSubtitle = "Deep Work finished."
            await body("toast-\(kind)", all, "studio")
        }
        all.state.toastMessage = nil
        all.state.isDraggingOver = true
        await body("drag", all, "studio")
        all.state.isDraggingOver = false
    }
}
