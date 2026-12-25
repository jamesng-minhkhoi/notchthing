import Foundation
import Testing
@testable import NotchThing

@Suite("PluginRuntimeAndMCP")
struct PluginRuntimeTests {
    /// A host whose Habits already has the four sample habits. A new install starts with none.
    private func hostWithHabits() throws -> PluginHostManager {
        let store = PluginStorageStore()
        let rows = [("read", "Read 20 min", "book.fill", "green"), ("run", "Morning run", "figure.run", "amber"),
                    ("meditate", "Meditate", "leaf.fill", "purple"), ("water", "Drink 2L water", "drop.fill", "blue")]
        store.setValue(pluginId: "com.notchthing.habit-tracker", key: "habits", value: .array(rows.map { id, name, icon, color in
            .object(["id": .string(id), "name": .string(name), "icon": .string(icon), "color": .string(color), "history": .object([:])])
        }))
        return PluginHostManager(storageStore: store)
    }

    private func repoPluginsDir() -> URL {
        // apps/macos/Tests/NotchThingTests/PluginRuntimeTests.swift -> repo root/plugins
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("plugins")
    }

    @Test("Loads focus-timer JS plugin, ticks countdown, and renders collapsed/expanded NotchNode")
    func focusTimerLifecycle() throws {
        let host = PluginHostManager()
        let dir = repoPluginsDir().appendingPathComponent("focus-timer")
        let manifest = try host.loadPlugin(from: dir, autoApprovePermissions: true)

        #expect(manifest.id == "com.notchthing.focus-timer")
        #expect(host.resolveCollapsedSlots() == nil) // idle before Start

        host.dispatchAction(pluginId: manifest.id, actionId: "toggle")
        host.tickAll()

        let collapsed = host.resolveCollapsedSlots()
        #expect(collapsed?.priority == 70)
        if case let .text(value, _, _, color, mono, _) = collapsed?.right {
            #expect(value == "24:59")
            #expect(color == .amber)
            #expect(mono == true)
        } else {
            Issue.record("Expected amber monospace countdown text in collapsed right slot")
        }

        let expanded = host.renderExpanded(pluginId: manifest.id)
        #expect(expanded != nil)
    }

    @Test("Enforces MCP bearer auth, capability permissions, and priority override via agent-monitor")
    func agentMonitorAndLocalMCP() throws {
        let host = PluginHostManager()
        let focusDir = repoPluginsDir().appendingPathComponent("focus-timer")
        let agentDir = repoPluginsDir().appendingPathComponent("agent-monitor")

        let focus = try host.loadPlugin(from: focusDir, autoApprovePermissions: true)
        let agent = try host.loadPlugin(from: agentDir, autoApprovePermissions: false)

        // Unapproved plugin cannot receive MCP calls
        let denied = host.callMCPTool(
            pluginId: agent.id,
            toolName: "update_status",
            argsJSON: #"{"message":"Building...","progress":0.5}"#
        )
        #expect(denied.contains("not granted"))

        // Approve mcp + notifications
        host.permissionStore.approve(pluginId: agent.id, permissions: [.mcp, .notifications])

        let server = LocalMCPServer(bearerToken: "nt_test_secret", hostManager: host)

        // Bad token -> 401
        let unauthorized = server.handleRawHTTPRequest(
            "POST /mcp HTTP/1.1\r\nAuthorization: Bearer wrong\r\n\r\n{\"method\":\"tools/list\"}"
        )
        #expect(unauthorized.status.hasPrefix("401"))

        // JSON-RPC 2.0 initialize handshake
        let initResp = server.handleRawHTTPRequest(
            "POST /mcp HTTP/1.1\r\nAuthorization: Bearer nt_test_secret\r\n\r\n{\"jsonrpc\":\"2.0\",\"id\":42,\"method\":\"initialize\"}"
        )
        #expect(initResp.status == "200 OK")
        #expect(initResp.body.contains("\"jsonrpc\":\"2.0\""))
        #expect(initResp.body.contains("notchthing-local-mcp"))

        // Start focus timer (priority 70), then push agent status (priority 90)
        host.dispatchAction(pluginId: focus.id, actionId: "toggle")
        let pushResp = server.handleRawHTTPRequest(
            "POST /mcp HTTP/1.1\r\nAuthorization: Bearer nt_test_secret\r\n\r\n{\"jsonrpc\":\"2.0\",\"id\":7,\"method\":\"tools/call\",\"params\":{\"name\":\"update_status\",\"arguments\":{\"agent\":\"Codex\",\"message\":\"All tests passed\",\"progress\":1.0,\"done\":true}}}"
        )
        #expect(pushResp.status == "200 OK")
        #expect(pushResp.body.contains("\"jsonrpc\":\"2.0\""))
        #expect(pushResp.body.contains("done"))

        // Priority 90 (agent-monitor) wins over Priority 70 (focus-timer) in Smart Priority mode
        let collapsed = host.resolveCollapsedSlots()
        #expect(collapsed?.priority == 90)
        #expect(host.recentNotifications.count == 1)
        #expect(host.recentNotifications.first?.title == "Codex Finished")

        // Switching to User-Pinned mode pins focus-timer to right slot
        host.collapsedMode = .userPinned
        host.pinnedRightPluginId = focus.id
        let pinned = host.resolveCollapsedSlots()
        if case let .text(value, _, _, _, _, _) = pinned?.right {
            #expect(value == "25:00")
        } else {
            Issue.record("Expected pinned focus timer in right slot")
        }
    }

    @Test("Smart Drop Router routes Finder files to file-shelf and supports remove action")
    func smartDropRouterAndFileShelf() throws {
        let host = PluginHostManager()
        let shelfDir = repoPluginsDir().appendingPathComponent("file-shelf")
        let shelf = try host.loadPlugin(from: shelfDir, autoApprovePermissions: true)

        let routedId = host.routeDrop(
            PluginDropPayload(kind: .file, value: "/Users/james/Proposal.pdf", fileName: "Proposal.pdf")
        )
        #expect(routedId == shelf.id)

        let collapsed = host.resolveCollapsedSlots()
        if case let .text(value, _, _, color, _, _) = collapsed?.right {
            #expect(value == "1 file")
            #expect(color == .blue)
        } else {
            Issue.record("Expected '1 file' badge in collapsed right slot")
        }

        host.dispatchAction(pluginId: shelf.id, actionId: "remove_file", payloadJSON: #"{"index":0}"#)
        #expect(host.resolveCollapsedSlots() == nil)
    }

    @Test("Idle plugins produce zero renderRevision redraws on tickAll")
    func idleTickCausesZeroRedraws() throws {
        let host = PluginHostManager()
        _ = try host.loadPlugin(from: repoPluginsDir().appendingPathComponent("focus-timer"), autoApprovePermissions: true)
        _ = try host.loadPlugin(from: repoPluginsDir().appendingPathComponent("agent-monitor"), autoApprovePermissions: true)
        _ = try host.loadPlugin(from: repoPluginsDir().appendingPathComponent("file-shelf"), autoApprovePermissions: true)

        let baseline = host.renderRevision
        for _ in 0..<10 {
            host.tickAll()
        }
        #expect(host.renderRevision == baseline)
    }

    @Test("SDK v2.0 capabilities: persistent storage, preferences, console logs, and rich UI nodes")
    func sdkV2CapabilitiesAndRichUI() throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let manifest = """
        {
          "id": "com.test.sdkv2",
          "name": "SDK v2 Test",
          "shortName": "Test",
          "icon": "sparkles",
          "version": "2.0.0",
          "minHostVersion": "2.0.0",
          "author": "test",
          "repository": "https://example.com",
          "description": "Tests storage, prefs, logs, and new UI primitives",
          "entry": "plugin.js",
          "permissions": [],
          "preferences": [
            { "key": "title", "title": "Title", "type": "text", "defaultValue": "Quick Note" }
          ]
        }
        """
        let pluginJS = """
        definePlugin({
          initialState: { note: "", volume: 0.5, enabled: true },
          onMount(ctx) {
            const saved = ctx.storage.get("note");
            if (typeof saved === "string") ctx.setState({ note: saved });
            console.log("mounted:" + ctx.preferences.title);
          },
          renderCollapsed() { return null; },
          renderExpanded(state) {
            return ui.vstack({ spacing: 6 }, [
              ui.input({ placeholder: "Type...", value: state.note, actionId: "set_note" }),
              ui.slider({ value: state.volume, min: 0, max: 1, actionId: "set_vol" }),
              ui.toggle({ label: "Active", value: state.enabled, actionId: "set_enabled" }),
              ui.grid({ columns: 2, spacing: 6 }, [ui.text("A"), ui.text("B")])
            ]);
          },
          onAction(id, payload, ctx) {
            if (id === "set_note" && payload) {
              ctx.setState({ note: payload.value });
              ctx.storage.set("note", payload.value);
            }
          }
        });
        """
        try manifest.write(to: tmpDir.appendingPathComponent("manifest.json"), atomically: true, encoding: .utf8)
        try pluginJS.write(to: tmpDir.appendingPathComponent("plugin.js"), atomically: true, encoding: .utf8)

        let storage = PluginStorageStore(baseDirectory: tmpDir)
        let host = PluginHostManager(storageStore: storage)
        let loaded = try host.loadPlugin(from: tmpDir, autoApprovePermissions: true)

        #expect(host.devLogs.contains(where: { $0.message == "mounted:Quick Note" }))
        host.dispatchAction(pluginId: loaded.id, actionId: "set_note", payloadJSON: #"{"value":"Persisted!"}"#)

        // Reload plugin in a brand-new host sharing the same storage directory -> verifies persistence across launches
        let host2 = PluginHostManager(storageStore: PluginStorageStore(baseDirectory: tmpDir))
        let reloaded = try host2.loadPlugin(from: tmpDir, autoApprovePermissions: true)
        let expanded = host2.renderExpanded(pluginId: reloaded.id)
        if case let .vstack(_, _, _, children, _) = expanded,
           case let .input(_, value, _, _) = children.first {
            #expect(value == "Persisted!")
        } else {
            Issue.record("Expected vstack with persisted input value")
        }
    }

    @Test("Crash circuit breaker trips after 3 errors and recovers on resetFault")
    func crashCircuitBreakerTripsAndRecovers() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("nt-crash-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let manifestJSON = """
        {
          "id": "com.test.crasher",
          "name": "Crasher",
          "shortName": "Crash",
          "icon": "bolt",
          "version": "1.0.0",
          "minHostVersion": "2.0.0",
          "author": "test",
          "repository": "https://example.com",
          "description": "Crash test",
          "entry": "plugin.js",
          "permissions": []
        }
        """
        let jsSource = """
        definePlugin({
          initialState: { ok: false },
          renderCollapsed: function() { return null; },
          renderExpanded: function() { return ui.text("ok"); },
          onAction: function(id, _payload, ctx) {
            if (id === "boom") { throw new Error("Simulated crash"); }
            if (id === "recover") { ctx.setState({ ok: true }); }
          }
        });
        """
        try manifestJSON.write(to: dir.appendingPathComponent("manifest.json"), atomically: true, encoding: .utf8)
        try jsSource.write(to: dir.appendingPathComponent("plugin.js"), atomically: true, encoding: .utf8)

        let host = PluginHostManager()
        _ = try host.loadPlugin(from: dir, autoApprovePermissions: true)

        host.dispatchAction(pluginId: "com.test.crasher", actionId: "boom")
        host.dispatchAction(pluginId: "com.test.crasher", actionId: "boom")
        #expect(host.faultInfo(pluginId: "com.test.crasher") == nil)

        host.dispatchAction(pluginId: "com.test.crasher", actionId: "boom")
        #expect(host.faultInfo(pluginId: "com.test.crasher") != nil)
        #expect(host.renderExpanded(pluginId: "com.test.crasher") == nil)

        host.resetFault(pluginId: "com.test.crasher")
        #expect(host.faultInfo(pluginId: "com.test.crasher") == nil)
        #expect(host.renderExpanded(pluginId: "com.test.crasher") != nil)
    }

    @Test("Keychain secret preferences, SHA-256 verification, and global shortcuts work deterministically")
    func secretsSha256AndShortcuts() throws {
        // 1. Secret preferences stored via SecretStore, not plaintext JSON
        let tempRoot = FileManager.default.temporaryDirectory.appendingPathComponent("nt-sec-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempRoot) }

        let memSecrets = InMemorySecretStore()
        let store = PluginStorageStore(baseDirectory: tempRoot, secretStore: memSecrets)
        store.setPreference(pluginId: "com.test.api", key: "apiKey", value: .string("sk-live-secret"), isSecret: true)
        let spec = PluginPreferenceSpec(key: "apiKey", title: "API Key", description: nil, type: "secret", defaultValue: nil, options: nil)
        let resolved = store.allPreferences(pluginId: "com.test.api", specs: [spec])
        #expect(resolved["apiKey"] == .string("sk-live-secret"))
        let plainFile = tempRoot.appendingPathComponent("PluginPrefs/com.test.api.json")
        #expect(!FileManager.default.fileExists(atPath: plainFile.path))

        // 2. SHA-256 verification & semver comparison
        let payload = Data("notchthing-plugin-bundle".utf8)
        let validDigest = PluginInstallerService.sha256Hex(of: payload)
        try PluginInstallerService.verifySHA256(data: payload, expectedHex: validDigest)
        var threwMismatch = false
        do {
            try PluginInstallerService.verifySHA256(data: payload, expectedHex: String(repeating: "0", count: 64))
        } catch PluginInstallError.checksumMismatch {
            threwMismatch = true
        }
        #expect(threwMismatch)
        #expect(PluginInstallerService.isNewerVersion("2.1.0", than: "2.0.9"))
        #expect(!PluginInstallerService.isNewerVersion("2.0.0", than: "2.0.0"))

        // 3. Global shortcut parsing & dispatch
        let parsed = ParsedShortcut.parse("option+command+f")
        #expect(parsed != nil)
        #expect(parsed?.matches(keyChar: "f", flags: [.option, .command]) == true)
        #expect(parsed?.matches(keyChar: "f", flags: [.command]) == false)
    }

    @Test("Event-driven process monitor detects multiple AI agents without hardcoding and exposes generic accentColor")
    func eventDrivenProcessMonitorDetectsMultipleAgents() async throws {
        let host = PluginHostManager()
        let agentDir = repoPluginsDir().appendingPathComponent("agent-monitor")
        _ = try host.loadPlugin(from: agentDir, autoApprovePermissions: true)

        let mockProvider = MockProcessSnapshotProvider(fixtures: [
            RunningProcessInfo(pid: 101, name: "antigravity", command: "antigravity ~/Desktop/Projects", cpu: 18.4, cwd: "~/Desktop/Projects"),
            RunningProcessInfo(pid: 202, name: "claude", command: "claude --project points-ask", cpu: 12.1, cwd: "~/Projects/points-ask"),
            RunningProcessInfo(pid: 303, name: "Finder", command: "/System/Library/CoreServices/Finder", cpu: 0.2, cwd: "~")
        ])

        let patterns = host.requestedProcessPatterns()
        #expect(patterns.contains("antigravity"))
        #expect(patterns.contains("claude"))

        let snapshot = await mockProvider.captureSnapshot(matching: patterns)
        #expect(snapshot.count == 2)

        // First dispatch mutates state and sets generic accentColor
        let mutatedFirst = host.dispatchProcessSnapshot(snapshot)
        #expect(mutatedFirst)
        #expect(host.collapsedRender(for: "com.notchthing.agent-monitor")?.accentColor == .blue)

        // Identical snapshot produces zero wakeups (battery-friendly event-driven gate)
        let mutatedSecond = host.dispatchProcessSnapshot(snapshot)
        #expect(!mutatedSecond)

        // Collapsed ear shows "2 AIs"
        let collapsed = host.resolveCollapsedSlots()
        if case .badge(let label, _, _) = collapsed?.left {
            #expect(label == "2 AIs")
        } else {
            Issue.record("Expected collapsed left badge showing '2 AIs'")
        }
    }

    @Test("ui.ring primitive renders in Focus Timer and system:sleep auto-pauses running timer")
    func focusTimerRingAndSleepAutoPause() throws {
        let host = PluginHostManager()
        let dir = repoPluginsDir().appendingPathComponent("focus-timer")
        _ = try host.loadPlugin(from: dir, autoApprovePermissions: true)

        host.dispatchAction(pluginId: "com.notchthing.focus-timer", actionId: "toggle")
        #expect(host.resolveCollapsedSlots() != nil)

        if case .vstack(_, _, _, let children, _) = host.renderCard(pluginId: "com.notchthing.focus-timer"),
           case .ring(let val, let label, _, _) = children.first {
            #expect(val > 0.9)
            #expect(label == "25:00")
        } else {
            Issue.record("Expected ui.ring node inside Focus Timer renderCard")
        }

        if case .vstack(_, _, _, let expChildren, _) = host.renderExpanded(pluginId: "com.notchthing.focus-timer"),
           expChildren.count >= 2,
           case .ruler(let rVal, let ticks, _) = expChildren[1] {
            #expect(rVal > 0.9)
            #expect(ticks == 41)
        } else {
            Issue.record("Expected ui.ruler precision dial inside Focus Timer renderExpanded")
        }

        let pausedOnSleep = host.broadcastSystemEvent(name: "system:sleep")
        #expect(pausedOnSleep)
        #expect(host.resolveCollapsedSlots()?.left == .icon(sfSymbol: "pause.fill", color: .secondary, size: 11))
    }

    @Test("Habit Tracker renders cards/list/hero, toggles habits, and supports log_habit MCP")
    func habitTrackerModesAndToggle() throws {
        let host = try hostWithHabits()
        let dir = repoPluginsDir().appendingPathComponent("habit-tracker")
        let manifest = try host.loadPlugin(from: dir, autoApprovePermissions: true)
        #expect(manifest.id == "com.notchthing.habit-tracker")

        // Collapsed wing starts at 0/4
        if case let .text(val, _, _, color, _, _) = host.resolveCollapsedSlots()?.right {
            #expect(val == "0/4")
            #expect(color == .primary)
        } else {
            Issue.record("Expected 0/4 in collapsed right slot")
        }

        // Default mode A ("cards") renders heatmap + pager in expanded view
        if case let .vstack(_, _, _, children, _) = host.renderExpanded(pluginId: manifest.id) {
            let hasHeatmap = children.contains { if case .heatmap = $0 { return true }; return false }
            #expect(hasHeatmap)
        } else {
            Issue.record("Expected vstack in Habit Tracker expanded view")
        }

        // Toggle first habit -> 1/4
        host.dispatchAction(pluginId: manifest.id, actionId: "toggle_habit", payloadJSON: #"{"index":0}"#)
        if case let .text(val, _, _, _, _, _) = host.resolveCollapsedSlots()?.right {
            #expect(val == "1/4")
        } else {
            Issue.record("Expected 1/4 after toggling first habit")
        }

        // Switch mode to "list" and "hero"
        host.dispatchAction(pluginId: manifest.id, actionId: "set_mode", payloadJSON: #"{"mode":"list"}"#)
        if case let .vstack(_, _, _, listChildren, _) = host.renderExpanded(pluginId: manifest.id) {
            #expect(listChildren.count == 5) // header + 4 habit rows
        } else {
            Issue.record("Expected 5 rows in list mode")
        }

        host.dispatchAction(pluginId: manifest.id, actionId: "set_mode", payloadJSON: #"{"mode":"hero"}"#)
        if case let .vstack(_, _, _, heroChildren, _) = host.renderExpanded(pluginId: manifest.id) {
            let hasHeatmap = heroChildren.contains { if case .heatmap = $0 { return true }; return false }
            #expect(hasHeatmap)
        } else {
            Issue.record("Expected heatmap in hero mode")
        }

        // MCP log_habit marks habit done
        let mcpRes = host.callMCPTool(pluginId: manifest.id, toolName: "log_habit", argsJSON: #"{"name":"run"}"#)
        #expect(mcpRes.contains("Morning run"))
    }

    @Test("NotchNode round-trips typed button, heatmap, pager, and file_tiles")
    func notchNodeNewPrimitivesCodable() throws {
        let nodes: [NotchNode] = [
            .button(
                label: "",
                icon: "Read",
                style: "check",
                actionId: "toggle",
                payloadJSON: nil,
                color: .green,
                size: .sm,
                active: true,
                disabled: false,
                a11yLabel: "Mark Read complete",
                a11yHint: "Double-tap to toggle"
            ),
            .heatmap(cells: [1, 0, -1], rows: 7, color: .amber, cellSize: 10, spacing: 2.5, todayIndex: 1, cellLabels: ["A", "B", ""]),
            .pager(count: 4, activeIndex: 1, dotColors: [.green, nil, .purple, nil], actionId: "jump"),
            .fileTiles(
                files: [FileTileItem(name: "Spec.pdf", path: "/tmp/Spec.pdf")],
                removeActionId: "rm",
                clearActionId: "clr",
                emptyTitle: "Drop",
                emptySubtitle: "Drag"
            )
        ]
        let data = try JSONEncoder().encode(nodes)
        let decoded = try JSONDecoder().decode([NotchNode].self, from: data)
        #expect(decoded == nodes)
    }

    @Test("Enforces minHostVersion and rejects missing SHA-256 checksums")
    func enforcesHostVersionAndChecksum() throws {
        #expect(throws: PluginInstallError.self) {
            try PluginInstallerService.verifySHA256(data: Data("abc".utf8), expectedHex: nil)
        }

        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }
        let m = """
        {"id":"com.test.future","name":"Future","shortName":"Fut","icon":"sparkles","version":"1.0.0","minHostVersion":"99.0.0","author":"t","repository":"https://example.com","description":"d","entry":"plugin.js","permissions":[]}
        """
        try m.write(to: tmpDir.appendingPathComponent("manifest.json"), atomically: true, encoding: .utf8)
        try "definePlugin({});".write(to: tmpDir.appendingPathComponent("plugin.js"), atomically: true, encoding: .utf8)

        let host = PluginHostManager()
        #expect(throws: PluginHostError.self) {
            _ = try host.loadPlugin(from: tmpDir)
        }
    }

    @Test("ProcessMatcher ignores spindump and GitHub Desktop false positives for 'pi'")
    func processMatcherBoundaryPreventsFalsePositives() {
        let patterns = ["antigravity", "claude", "codex", "opencode", "pi", "aider"]
        let entries = [
            RunningProcessInfo(pid: 10, name: "spindump", command: "/usr/sbin/spindump", cpu: 0),
            RunningProcessInfo(pid: 11, name: "spindump_agent", command: "/usr/libexec/spindump_agent", cpu: 0),
            RunningProcessInfo(
                pid: 12,
                name: "GitHub Desktop Helper",
                command: "/Applications/GitHub Desktop.app/Contents/MacOS/GitHub Desktop Helper --enable-features=ScreenCaptureKitPickerScreen",
                cpu: 0
            ),
            RunningProcessInfo(pid: 13, name: "pi", command: "/usr/local/bin/pi --chat", cpu: 1.5),
            RunningProcessInfo(pid: 14, name: "claude", command: "claude --project notchthing", cpu: 4.0)
        ]
        let matched = ProcessMatcher.match(entries: entries, patterns: patterns)
        #expect(matched.map(\.pid) == [13, 14])
    }

    @Test("Quick Notes declares notes+clipboard permissions and renders Apple Notes feed")
    func quickNotesManifestAndRender() throws {
        let host = PluginHostManager()
        let dir = repoPluginsDir().appendingPathComponent("quick-notes")
        let manifest = try host.loadPlugin(from: dir, autoApprovePermissions: true)
        #expect(manifest.permissions.contains(.notes))
        #expect(manifest.permissions.contains(.clipboard))
        if case let .vstack(_, _, _, children, _) = host.renderExpanded(pluginId: manifest.id) {
            #expect(children.count >= 2)
        } else {
            Issue.record("Expected vstack in Quick Notes expanded view")
        }
    }

    @Test("Pocket captures clipboard:change events, pins clips, and preserves pinned on clear")
    func pocketClipboardCaptureAndPin() throws {
        let host = PluginHostManager()
        let dir = repoPluginsDir().appendingPathComponent("file-shelf")
        let manifest = try host.loadPlugin(from: dir, autoApprovePermissions: true)
        #expect(manifest.shortName == "Pocket")

        _ = host.broadcastSystemEvent(
            name: "clipboard:change",
            payloadJSON: #"{"text":"https://apple.com"}"#,
            requiring: .clipboard
        )
        _ = host.broadcastSystemEvent(
            name: "clipboard:change",
            payloadJSON: ##"{"text":"#30D158"}"##,
            requiring: .clipboard
        )

        if case let .text(val, _, _, _, _, _) = host.resolveCollapsedSlots()?.right {
            #expect(val == "2 items")
        } else {
            Issue.record("Expected '2 items' in Pocket collapsed right slot")
        }

        // Pin first clip (#30D158), then clear_all -> only pinned remains
        host.dispatchAction(pluginId: manifest.id, actionId: "pin_item", payloadJSON: #"{"index":0}"#)
        host.dispatchAction(pluginId: manifest.id, actionId: "clear_all")
        if case let .text(val, _, _, _, _, _) = host.resolveCollapsedSlots()?.right {
            #expect(val == "1 item")
        } else {
            Issue.record("Expected pinned clip to survive clear_all")
        }

        // Capture pasteboard image -> renders ui.mosaic in card
        _ = host.broadcastSystemEvent(
            name: "clipboard:change",
            payloadJSON: #"{"kind":"image","path":"/tmp/mock-shot.png"}"#,
            requiring: .clipboard
        )
        if case let .mosaic(items, _, _, _, _, _, _, _) = host.renderCard(pluginId: manifest.id) {
            #expect(items.count == 2)
            #expect(items.contains(where: { $0.kind == "image" }))
        } else {
            Issue.record("Expected ui.mosaic in Pocket renderCard")
        }

        // onKeyDown: arrowRight picks the first item and delete removes it
        #expect(host.dispatchKey(pluginId: manifest.id, key: "arrowRight") == true)
        #expect(host.dispatchKey(pluginId: manifest.id, key: "delete") == true)
        if case let .text(val, _, _, _, _, _) = host.resolveCollapsedSlots()?.right {
            #expect(val == "1 file")
        } else {
            Issue.record("Expected 1 item remaining after onKeyDown delete")
        }
        #expect(host.dispatchKey(pluginId: manifest.id, key: "unknown") == false)
    }

    @Test("Habit Tracker handles onKeyDown navigation and toggle")
    func habitTrackerHandlesKeyDownNavigationAndToggle() throws {
        let host = try hostWithHabits()
        let dir = repoPluginsDir().appendingPathComponent("habit-tracker")
        let manifest = try host.loadPlugin(from: dir, autoApprovePermissions: true)

        let before = host.resolveCollapsedSlots()?.right
        #expect(host.dispatchKey(pluginId: manifest.id, key: "arrowRight") == true)
        #expect(host.dispatchKey(pluginId: manifest.id, key: "space") == true)
        let after = host.resolveCollapsedSlots()?.right
        #expect(before != after)
        #expect(host.dispatchKey(pluginId: manifest.id, key: "unknown") == false)
    }

    @Test("Collapsed slot resolver isolates per-side pins and prevents silent pin override")
    func collapsedSlotPerSideIsolation() throws {
        let host = try hostWithHabits()
        let habitsDir = repoPluginsDir().appendingPathComponent("habit-tracker")
        let pocketDir = repoPluginsDir().appendingPathComponent("file-shelf")
        let habits = try host.loadPlugin(from: habitsDir, autoApprovePermissions: true)
        let pocket = try host.loadPlugin(from: pocketDir, autoApprovePermissions: true)

        // Pin only left ear to Pocket; right ear still resolves via smartPriority to Habits (55 > 40)
        host.pinnedLeftPluginId = pocket.id
        host.pinnedRightPluginId = nil
        let resolved = host.resolveCollapsedSlots()
        #expect(resolved?.left == host.collapsedRender(for: pocket.id)?.left)
        #expect(resolved?.right == host.collapsedRender(for: habits.id)?.right)

        // Explicit pin to a missing/idle plugin is never silently hijacked by another plugin
        host.pinnedLeftPluginId = "com.example.unavailable"
        let missingPin = host.resolveCollapsedSlots()
        #expect(missingPin?.left == nil)
        #expect(missingPin?.right != nil)

        // Negative carouselIndex in autoCycle never crashes
        host.pinnedLeftPluginId = nil
        host.collapsedMode = .autoCycle
        host.carouselIndex = -3
        #expect(host.resolveCollapsedSlots() != nil)
    }

    @Test("loadPlugin does not overwrite user-revoked permissions on subsequent launches")
    func loadPluginPreservesRevokedPermissions() throws {
        let host = PluginHostManager()
        let dir = repoPluginsDir().appendingPathComponent("file-shelf")
        let manifest = try host.loadPlugin(from: dir, autoApprovePermissions: true)
        #expect(host.permissionStore.isAllowed(pluginId: manifest.id, permission: .clipboard) == true)

        host.permissionStore.setPermission(.clipboard, granted: false, for: manifest.id)
        _ = try host.loadPlugin(from: dir, autoApprovePermissions: true)
        #expect(host.permissionStore.isAllowed(pluginId: manifest.id, permission: .clipboard) == false)
    }

    @Test("loadPlugin auto-approves newly added manifest permissions on upgrade from legacy store")
    func loadPluginApprovesNewPermissionsOnUpgrade() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("notchthing-perm-upgrade-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let permURL = tempDir.appendingPathComponent("permissions.json")
        let legacyJSON = #"{"com.notchthing.quick-notes":["clipboard"]}"#
        try Data(legacyJSON.utf8).write(to: permURL)

        let store = PluginPermissionStore(storageURL: permURL)
        let host = PluginHostManager(permissionStore: store)
        let notesDir = repoPluginsDir().appendingPathComponent("quick-notes")
        let manifest = try host.loadPlugin(from: notesDir, autoApprovePermissions: true)
        #expect(host.permissionStore.isAllowed(pluginId: manifest.id, permission: .notes) == true)
        #expect(host.permissionStore.isAllowed(pluginId: manifest.id, permission: .clipboard) == true)

        // Explicit user revocation must persist across reloads from disk
        host.permissionStore.setPermission(.notes, granted: false, for: manifest.id)
        let reloadedStore = PluginPermissionStore(storageURL: permURL)
        let reloadedHost = PluginHostManager(permissionStore: reloadedStore)
        _ = try reloadedHost.loadPlugin(from: notesDir, autoApprovePermissions: true)
        #expect(reloadedHost.permissionStore.isAllowed(pluginId: manifest.id, permission: .notes) == false)
        #expect(reloadedHost.permissionStore.isAllowed(pluginId: manifest.id, permission: .clipboard) == true)

        // Declining a permission during initial approval sheet also persists
        reloadedStore.approve(pluginId: manifest.id, permissions: [.notes], declined: [.clipboard])
        reloadedStore.approveMissing(pluginId: manifest.id, permissions: [.notes, .clipboard])
        #expect(reloadedStore.isAllowed(pluginId: manifest.id, permission: .notes) == true)
        #expect(reloadedStore.isAllowed(pluginId: manifest.id, permission: .clipboard) == false)
    }

    @Test("mergeRegistry never drops or downgrades bundled plugins when remote registry is stale")
    func mergeRegistryPreservesBundledPlugins() {
        let staleRemote: [RegistryEntry] = [
            RegistryEntry(
                id: "com.notchthing.quick-notes",
                name: "Quick Notes",
                shortName: "Notes",
                author: "notchthing",
                official: true,
                builtIn: false,
                description: "Old v1.0.0 description",
                repo: "jamesng-minhkhoi/notchthing",
                path: "plugins/quick-notes",
                latestVersion: "1.0.0",
                minHostVersion: "2.1.0",
                permissions: [.clipboard],
                dropTypes: [.text]
            ),
            RegistryEntry(
                id: "com.community.weather",
                name: "Weather",
                shortName: "Weather",
                author: "community",
                official: false,
                builtIn: false,
                description: "Community weather widget",
                repo: "community/weather",
                path: nil,
                latestVersion: "1.2.0",
                minHostVersion: "2.1.0",
                permissions: [.network],
                dropTypes: []
            )
        ]

        let merged = BuiltInPluginCatalog.mergeRegistry(
            bundled: BuiltInPluginCatalog.fallbackEntries,
            remote: staleRemote
        )

        #expect(merged.contains(where: { $0.id == "com.notchthing.habit-tracker" }))
        #expect(merged.contains(where: { $0.id == "com.community.weather" }))
        let quickNotes = merged.first(where: { $0.id == "com.notchthing.quick-notes" })
        #expect(quickNotes?.latestVersion == "2.1.0")
        #expect(quickNotes?.permissions.contains(.notes) == true)
    }

    @Test("ensureBundledPluginsInstalled refreshes changed bundled scripts at the same version")
    func bundledPluginsRefreshChangedScripts() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("notchthing-seed-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        BuiltInPluginCatalog.ensureBundledPluginsInstalled(in: tempDir)
        let notesScript = tempDir.appendingPathComponent("com.notchthing.quick-notes/plugin.js")
        #expect(FileManager.default.fileExists(atPath: notesScript.path))

        // Simulate stale plugin.js with same manifest version
        try Data("// stale script".utf8).write(to: notesScript)
        BuiltInPluginCatalog.ensureBundledPluginsInstalled(in: tempDir)
        let refreshed = try String(contentsOf: notesScript, encoding: .utf8)
        #expect(refreshed != "// stale script")
        #expect(refreshed.contains("saveState"))
        #expect(!refreshed.contains("Saved to Apple Notes"))
    }

    @Test("NotchNode hover_row round-trips content, trailing, and hover actions")
    func notchNodeHoverRowRoundTrips() throws {
        let node = NotchNode.hoverRow(
            spacing: 10,
            content: [.text(value: "GOALS", size: .xs, weight: "medium", color: .primary, mono: nil, lines: 1)],
            trailing: .text(value: "2m", size: .xs, weight: nil, color: .muted, mono: true, lines: 1),
            actions: [
                .button(
                    label: "",
                    icon: "doc.on.doc",
                    style: "icon_halo",
                    actionId: "copy_note",
                    payloadJSON: nil,
                    color: nil,
                    size: nil,
                    active: nil,
                    disabled: nil,
                    a11yLabel: "Copy note",
                    a11yHint: nil
                )
            ],
            detail: .text(value: "PID 1234 · CPU 2%", size: .xs, weight: nil, color: .muted, mono: true, lines: 1),
            contextMenu: [
                NotchMenuItem(label: "Rename", icon: "pencil", actionId: "rename", payloadJSON: #"{"id":"1"}"#),
                NotchMenuItem(label: "Delete", icon: "trash", destructive: true, actionId: "delete", payloadJSON: #"{"id":"1"}"#)
            ]
        )
        let encoded = try JSONEncoder().encode(node)
        let decoded = try JSONDecoder().decode(NotchNode.self, from: encoded)
        #expect(decoded == node)

        let menuBtn = NotchNode.button(
            label: "",
            icon: "ellipsis",
            style: "icon_halo",
            actionId: "",
            payloadJSON: nil,
            color: nil,
            size: nil,
            active: nil,
            disabled: nil,
            a11yLabel: "Options",
            a11yHint: nil,
            menuItems: [NotchMenuItem(label: "Delete", icon: "trash", destructive: true, actionId: "del", payloadJSON: nil)]
        )
        let decodedBtn = try JSONDecoder().decode(NotchNode.self, from: try JSONEncoder().encode(menuBtn))
        #expect(decodedBtn == menuBtn)

        let silkStack = NotchNode.vstack(spacing: 8, align: "leading", padding: nil, children: [node], motion: "snappy")
        let decodedStack = try JSONDecoder().decode(NotchNode.self, from: try JSONEncoder().encode(silkStack))
        #expect(decodedStack == silkStack)
    }

    @Test("ProcessMatcher filters background helpers and daemons while keeping real claude/agy sessions")
    func processMatcherFiltersBackgroundHelpers() {
        let entries: [RunningProcessInfo] = [
            RunningProcessInfo(pid: 101, name: "opencode.exe", command: "/opt/homebrew/bin/opencode.exe serve --service", cpu: 0.0),
            RunningProcessInfo(pid: 102, name: "bun", command: "/Users/me/.bun/bin/bun /Users/me/.codex/plugins/cache/claude-mem/worker-service.cjs --daemon", cpu: 0.0),
            RunningProcessInfo(pid: 103, name: "claude", command: "/Users/me/.local/bin/claude --chrome-native-host", cpu: 0.0),
            RunningProcessInfo(pid: 104, name: "ChatGPT for Chrome", command: "/Users/me/.codex/plugins/cache/openai-bundled/chrome/extension-host chrome-extension://abc/", cpu: 0.0),
            RunningProcessInfo(pid: 105, name: "claude", command: "claude", cpu: 5.5),
            RunningProcessInfo(pid: 106, name: "agy", command: "agy --dangerously-skip-permissions", cpu: 2.1),
            RunningProcessInfo(pid: 107, name: "Cursor Helper (Renderer)", command: "/Applications/Cursor.app/Contents/Frameworks/Cursor Helper (Renderer).app/Contents/MacOS/Cursor Helper (Renderer)", cpu: 1.2),
            RunningProcessInfo(pid: 108, name: "Cursor", command: "/Applications/Cursor.app/Contents/MacOS/Cursor", cpu: 3.4)
        ]
        let matched = ProcessMatcher.match(
            entries: entries,
            patterns: ["antigravity", "agy", "claude", "codex", "cursor", "opencode", "pi", "aider"],
            excludingPID: -1
        )
        let pids = Set(matched.map(\.pid))
        #expect(pids == Set([105, 106, 108]))
    }

    @Test("Agent Monitor shows one row per agent, with its limits when expanded and no fake bar without them")
    func agentMonitorMergesSessionsAndLimits() throws {
        let host = PluginHostManager()
        let manifest = try host.loadPlugin(from: repoPluginsDir().appendingPathComponent("agent-monitor"), autoApprovePermissions: true)
        func page() throws -> String { String(decoding: try JSONEncoder().encode(host.renderExpanded(pluginId: manifest.id)), as: UTF8.self) }
        func act(_ action: String, _ payload: String? = nil) { host.dispatchAction(pluginId: manifest.id, actionId: action, payloadJSON: payload) }
        func send(_ limits: [AccountUsageLimit]) throws {
            let accounts = [
                LocalAccountUsageInfo(id: "claude", agent: "Claude Code", brand: "claude", email: "user@example.com", plan: "Max 5x", detail: "3 sessions today", sessionsToday: 3, limits: limits),
                LocalAccountUsageInfo(id: "codex", agent: "Codex", brand: "codex", email: "Local CLI", plan: "CLI", detail: "Idle today", sessionsToday: 1, sessionsLast30d: 9)
            ]
            _ = host.broadcastSystemEvent(name: "usage", payloadJSON: String(decoding: try JSONEncoder().encode(accounts), as: UTF8.self))
        }
        host.dispatchProcessSnapshot([
            RunningProcessInfo(pid: 201, name: "agy", command: "agy --dangerously-skip-permissions", cpu: 2.4, cwd: "~/Projects/notchthing"),
            RunningProcessInfo(pid: 202, name: "claude", command: "claude", cpu: 0.0, cwd: "~/Projects/app"),
            RunningProcessInfo(pid: 203, name: "claude", command: "claude", cpu: 6.0, cwd: "~/Projects/app"),
            RunningProcessInfo(pid: 204, name: "claude", command: "claude", cpu: 0.0, cwd: "~/Projects/api")
        ])
        let now = Date().timeIntervalSince1970 * 1000
        try send([
            AccountUsageLimit(label: "5-hour", percentUsed: 61.6, resetsAt: now + 7_830_000, updatedAt: now),
            AccountUsageLimit(label: "Weekly", percentUsed: 92, resetsAt: now + 274_000_000, updatedAt: now)
        ])
        let list = try page()
        #expect(list.contains("Antigravity") && list.contains("2 projects") && list.contains("Not running"))
        #expect(list.components(separatedBy: "\"type\":\"hover_row\"").count == 4)
        #expect(!list.contains("Live (") && !list.contains("tab_usage") && !list.contains("\"type\":\"progress\""))

        act("toggle_expand", #"{"id":"Claude Code"}"#)
        let open = try page()
        #expect(open.contains("62% used") && open.contains("92% used") && open.contains("resets in 2h"))
        #expect(open.components(separatedBy: "\"type\":\"progress\"").count == 3)
        #expect(open.contains("~\\/Projects\\/api") && !open.contains("PID") && !open.contains("open_options"))

        // A passed reset hides the old number and offers the live feed; an old reading says its age.
        try send([
            AccountUsageLimit(label: "5-hour", percentUsed: 62, resetsAt: now - 60_000, updatedAt: now - 90_000_000),
            AccountUsageLimit(label: "Weekly", percentUsed: 31, resetsAt: now + 274_000_000, updatedAt: now - 90_000_000)
        ])
        let stale = try page()
        #expect(stale.contains("Reset since last check") && !stale.contains("62% used"))
        #expect(stale.contains("Updated 1d ago") && stale.contains("open_options"))

        act("toggle_expand", #"{"id":"Codex"}"#)
        let noLimits = try page()
        #expect(noLimits.contains("1 session today · 9 in 30 days"))
        #expect(!noLimits.contains("\"type\":\"progress\"") && !noLimits.contains("open_options"))

        act("open_activity", #"{"agent":"Claude Code"}"#)
        let activity = try page()
        #expect(activity.contains("\"type\":\"heatmap\"") && activity.contains("chevron.left") && activity.contains("Max 5x"))
        #expect(activity.contains("31% used") && !activity.contains("Click a day to pin"))
    }

    @Test("Agent Monitor keeps scanned account details when an agent pushes partial usage over MCP")
    func agentMonitorPartialUsagePush() throws {
        let host = PluginHostManager()
        let manifest = try host.loadPlugin(from: repoPluginsDir().appendingPathComponent("agent-monitor"), autoApprovePermissions: true)
        let account = LocalAccountUsageInfo(id: "codex", agent: "Codex", brand: "codex", email: "user@example.com", plan: "Plus", detail: "Ready")
        _ = host.broadcastSystemEvent(name: "usage", payloadJSON: String(decoding: try JSONEncoder().encode([account]), as: UTF8.self))
        _ = host.callMCPTool(pluginId: manifest.id, toolName: "update_usage", argsJSON: #"{"agent":"Codex","percentUsed":40,"detail":"1.2M tok"}"#)
        host.dispatchAction(pluginId: manifest.id, actionId: "open_activity", payloadJSON: #"{"agent":"Codex"}"#)
        let page = String(decoding: try JSONEncoder().encode(host.renderExpanded(pluginId: manifest.id)), as: UTF8.self)
        #expect(page.contains("user@example.com") && page.contains("Plus") && page.contains("40% used") && page.contains("1.2M tok"))

        // Aider shares OpenCode's mark but not its page, and a finished session never hides one that needs you.
        func call(_ tool: String, _ args: String) { _ = host.callMCPTool(pluginId: manifest.id, toolName: tool, argsJSON: args) }
        call("update_usage", #"{"agent":"OpenCode","percentUsed":11}"#)
        call("update_usage", #"{"agent":"Aider","percentUsed":22}"#)
        host.dispatchAction(pluginId: manifest.id, actionId: "open_activity", payloadJSON: #"{"agent":"Aider"}"#)
        let aider = String(decoding: try JSONEncoder().encode(host.renderExpanded(pluginId: manifest.id)), as: UTF8.self)
        #expect(aider.contains("22% used") && !aider.contains("11% used"))
        host.dispatchAction(pluginId: manifest.id, actionId: "close_activity")
        call("update_status", #"{"agent":"Aider","message":"Approve edit?","needsInput":true}"#)
        let list = String(decoding: try JSONEncoder().encode(host.renderExpanded(pluginId: manifest.id)), as: UTF8.self)
        let first = try #require(list.range(of: "Approve edit?")), codex = try #require(list.range(of: "\"Codex\""))
        #expect(first.lowerBound < codex.lowerBound && list.contains("status:sonar"))
    }

    @Test("Habit Tracker supports detail dive-in, inline rename, and centered dot pager without chevrons")
    func habitTrackerDetailAndRename() throws {
        let host = try hostWithHabits()
        let dir = repoPluginsDir().appendingPathComponent("habit-tracker")
        let manifest = try host.loadPlugin(from: dir, autoApprovePermissions: true)

        let cardsJSON = String(data: try JSONEncoder().encode(host.renderExpanded(pluginId: manifest.id)), encoding: .utf8) ?? ""
        #expect(!cardsJSON.contains("chevron.left"))
        #expect(!cardsJSON.contains("chevron.right"))

        host.dispatchAction(pluginId: manifest.id, actionId: "open_detail", payloadJSON: #"{"index":0}"#)
        host.dispatchAction(pluginId: manifest.id, actionId: "start_rename")
        host.dispatchAction(pluginId: manifest.id, actionId: "rename_draft", payloadJSON: #"{"value":"Read 30 min"}"#)
        host.dispatchAction(pluginId: manifest.id, actionId: "save_rename")
        let renamedJSON = String(data: try JSONEncoder().encode(host.renderExpanded(pluginId: manifest.id)), encoding: .utf8) ?? ""
        #expect(renamedJSON.contains("Read 30 min"))
        #expect(renamedJSON.contains("chevron.left"))
        #expect(renamedJSON.contains("\"ellipsis\""))
        #expect(!renamedJSON.contains("\"delete_habit\""))

        // Safe 2-step delete requires confirmation before removing habit
        host.dispatchAction(pluginId: manifest.id, actionId: "request_delete_habit", payloadJSON: #"{"index":0}"#)
        let confirmJSON = String(data: try JSONEncoder().encode(host.renderExpanded(pluginId: manifest.id)), encoding: .utf8) ?? ""
        #expect(confirmJSON.contains("Read 30 min"))
        #expect(confirmJSON.contains("confirm_delete_habit"))

        host.dispatchAction(pluginId: manifest.id, actionId: "cancel_delete_habit")
        let cancelledJSON = String(data: try JSONEncoder().encode(host.renderExpanded(pluginId: manifest.id)), encoding: .utf8) ?? ""
        #expect(cancelledJSON.contains("Read 30 min"))
        #expect(!cancelledJSON.contains("confirm_delete_habit"))

        host.dispatchAction(pluginId: manifest.id, actionId: "request_delete_habit", payloadJSON: #"{"index":0}"#)
        host.dispatchAction(pluginId: manifest.id, actionId: "confirm_delete_habit", payloadJSON: #"{"index":0}"#)
        let deletedJSON = String(data: try JSONEncoder().encode(host.renderExpanded(pluginId: manifest.id)), encoding: .utf8) ?? ""
        #expect(!deletedJSON.contains("Read 30 min"))
    }
}
