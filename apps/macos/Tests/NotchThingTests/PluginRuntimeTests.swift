import Foundation
import Testing
@testable import NotchThing

@Suite("PluginRuntimeAndMCP")
struct PluginRuntimeTests {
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
            #expect(value == "1 files")
            #expect(color == .blue)
        } else {
            Issue.record("Expected '1 files' badge in collapsed right slot")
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
}
