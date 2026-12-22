import Foundation
import Testing
@testable import NotchThing

@Suite("SystemTelemetry")
struct SystemTelemetryTests {
    private static let sampleFixture = SystemTelemetrySnapshot(
        cpu: .init(totalPercent: 28.0, userPercent: 20.0, systemPercent: 8.0, gpuPercent: 14.0, cores: 10),
        memory: .init(usedGB: 16.2, totalGB: 32.0, percent: 51.0, swapGB: 0.0, pressure: "Normal"),
        network: .init(
            iface: "en0",
            ip: "192.168.1.42",
            rxBytesPerSec: 2_400_000,
            txBytesPerSec: 400_000,
            sessionRxBytes: 4_200_000_000,
            sessionTxBytes: 680_000_000
        ),
        disk: .init(freeGB: 200, totalGB: 512, usedPercent: 61, readBytesPerSec: 18_000_000, writeBytesPerSec: 6_000_000),
        power: .init(batteryPercent: 88, isCharging: false, watts: 11.8, cycleCount: 114, healthPercent: 96),
        thermal: .init(state: "Nominal", tempC: 52.0),
        fans: [
            .init(index: 0, name: "Left Fan", rpm: 1840, minRPM: 1200, maxRPM: 5800, mode: "auto"),
            .init(index: 1, name: "Right Fan", rpm: 1810, minRPM: 1200, maxRPM: 5800, mode: "auto")
        ],
        topProcesses: [
            .init(pid: 4120, name: "Xcode", cpu: 42.0, memoryMB: 3890)
        ]
    )

    @Test("Permission telemetry decodes and exposes display title")
    func permissionRoundTrip() throws {
        let json = Data(#"["telemetry","network"]"#.utf8)
        let decoded = try JSONDecoder().decode([PluginPermission].self, from: json)
        #expect(decoded == [.telemetry, .network])
        #expect(PluginPermission.telemetry.displayTitle == "System Telemetry")
    }

    private func makeTelemetryFixtureDir() throws -> URL {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("nt-tel-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        let manifest = """
        {
          "id": "com.test.telemetry",
          "name": "Telemetry Test",
          "shortName": "Tel",
          "icon": "cpu",
          "version": "1.0.0",
          "minHostVersion": "2.4.0",
          "author": "test",
          "repository": "test/tel",
          "description": "Test",
          "entry": "plugin.js",
          "permissions": ["telemetry"]
        }
        """
        let pluginJS = """
        definePlugin({
          initialState: { cpu: -1, iface: "" },
          onEvent: function(name, payload, ctx) {
            if (name === "telemetry" && payload && payload.cpu) {
              ctx.setState({ cpu: payload.cpu.totalPercent, iface: payload.network.iface });
            }
          },
          renderCollapsed: function(s) {
            if (s.cpu < 0) return null;
            return { left: ui.text(String(s.cpu), { size: "xs" }), priority: 40 };
          },
          renderExpanded: function(s) {
            return ui.text(s.iface + " " + String(s.cpu));
          }
        });
        """
        try manifest.write(to: tmp.appendingPathComponent("manifest.json"), atomically: true, encoding: .utf8)
        try pluginJS.write(to: tmp.appendingPathComponent("plugin.js"), atomically: true, encoding: .utf8)
        return tmp
    }

    @Test("Coordinator dispatches telemetry event only when telemetry permission is granted")
    func coordinatorTelemetryGating() async throws {
        let tmp = try makeTelemetryFixtureDir()
        defer { try? FileManager.default.removeItem(at: tmp) }

        let coordinator = PluginRuntimeCoordinator(
            telemetryProvider: MockTelemetrySnapshotProvider(fixture: Self.sampleFixture),
            appSupportRootURL: tmp.appendingPathComponent("AppSupport")
        )
        _ = try coordinator.host.loadPlugin(from: tmp, autoApprovePermissions: false)

        let denied = await coordinator.refreshTelemetryNow()
        #expect(denied == false)
        #expect(coordinator.host.collapsedRender(for: "com.test.telemetry") == nil)

        coordinator.host.permissionStore.approve(pluginId: "com.test.telemetry", permissions: [.telemetry])
        let granted = await coordinator.refreshTelemetryNow()
        #expect(granted == true)
        if case let .text(label, _, _, _, _, _) = coordinator.host.collapsedRender(for: "com.test.telemetry")?.left {
            #expect(label == "28")
        } else {
            Issue.record("Expected telemetry CPU label in collapsed slot")
        }
    }

    @Test("Live MacSystemTelemetryProvider captures valid CPU, memory, and disk readings")
    func liveTelemetrySmoke() async {
        let provider = MacSystemTelemetryProvider()
        _ = await provider.captureSnapshot(refreshProcesses: true)
        let snap = await provider.captureSnapshot(refreshProcesses: false)
        #expect(snap.cpu.cores > 0)
        #expect(snap.memory.totalGB > 0)
        #expect(snap.disk.totalGB > 0)
        #expect(!snap.topProcesses.isEmpty)
        #expect(["Nominal", "Warm", "High", "Critical"].contains(snap.thermal.state))
    }
}
