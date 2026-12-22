import Foundation
import SwiftUI
import Testing
@testable import NotchThing

@Suite("HUD performance and consistency regressions")
@MainActor
struct HUDPerformanceRegressionTests {
    @Test("Only changed digits roll, aligned from the right")
    func changedDigits() {
        #expect(RollingDigitsText.changedIndices(from: Array("24:59"), to: Array("24:58")) == [4])
        #expect(RollingDigitsText.changedIndices(from: Array("99%"), to: Array("100%")) == [0, 1, 2])
        #expect(RollingDigitsText.changedIndices(from: Array("42"), to: Array("42")).isEmpty)
    }

    @Test("Roll direction follows the number")
    func rollDirection() {
        #expect(RollingDigitsText.isRising(from: "9%", to: "10%"))
        #expect(!RollingDigitsText.isRising(from: "5.2G free", to: "5.1G free"))
        #expect(!RollingDigitsText.isRising(from: "24:58", to: "24:57"))
        #expect(RollingDigitsText.isRising(from: "09:59", to: "10:00"))
    }

    @Test("A card that throws reports its error even when the collapsed render succeeds")
    func cardErrorIsNotIdle() throws {
        let host = try makeHost(js: """
        definePlugin({ initialState: {},
          renderCollapsed() { return { left: ui.text("ok"), accentColor: "blue" }; },
          renderExpanded() { throw new Error("Cannot read notes"); } });
        """)
        #expect(host.renderCard(pluginId: "com.test.hud") == nil)
        _ = host.resolveCollapsedSlots()
        #expect(host.faultInfo(pluginId: "com.test.hud", card: true)?.contains("Cannot read notes") == true)
    }

    @Test("An intentionally empty card is idle, not a fault")
    func emptyCardIsIdle() throws {
        let host = try makeHost(js: "definePlugin({ initialState: {}, renderExpanded() { return null; } });")
        #expect(host.renderCard(pluginId: "com.test.hud") == nil)
        #expect(host.faultInfo(pluginId: "com.test.hud", card: true) == nil)
    }

    @Test("Card and stage errors stay separate")
    func surfaceErrorsAreSeparate() throws {
        let card = try makeHost(js: """
        definePlugin({ initialState: {}, renderCard() { throw new Error("card"); }, renderExpanded() { return ui.text("ok"); } });
        """)
        #expect(card.renderCard(pluginId: "com.test.hud") == nil)
        #expect(card.renderExpanded(pluginId: "com.test.hud") != nil)
        #expect(card.faultInfo(pluginId: "com.test.hud", card: true) != nil)
        #expect(card.faultInfo(pluginId: "com.test.hud") == nil)

        let stage = try makeHost(js: """
        definePlugin({ initialState: {}, renderCard() { return null; }, renderExpanded() { throw new Error("stage"); } });
        """)
        #expect(stage.renderExpanded(pluginId: "com.test.hud") == nil)
        #expect(stage.renderCard(pluginId: "com.test.hud") == nil)
        #expect(stage.faultInfo(pluginId: "com.test.hud", card: true) == nil)
    }

    @Test("Merged collapsed slots keep the plugin accent for the Overview glow")
    func overviewAccent() throws {
        let host = try makeHost(js: """
        definePlugin({ initialState: {}, renderCollapsed() { return { left: ui.text("ok"), accentColor: "blue" }; } });
        """)
        #expect(host.resolveCollapsedSlots()?.accentColor == .blue)
        #expect(NotchAuraStyle.color(for: .blue) == MagnetiteColor.accentBlue)
    }

    @Test("Only a success toast without a track drops the music styling")
    func plainToast() {
        #expect(NotchToastKind.success.isPlain(track: nil))
        #expect(!NotchToastKind.error.isPlain(track: nil))
    }

    private func makeHost(js: String) throws -> PluginHostManager {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let dir = root.appendingPathComponent("plugin")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let manifest = """
        {"id":"com.test.hud","name":"HUD","shortName":"HUD","version":"1.0.0","author":"t","description":"t",
        "repository":"t/t","icon":"star","minHostVersion":"2.0.0","entry":"plugin.js","permissions":[]}
        """
        try manifest.write(to: dir.appendingPathComponent("manifest.json"), atomically: true, encoding: .utf8)
        try js.write(to: dir.appendingPathComponent("plugin.js"), atomically: true, encoding: .utf8)
        let host = PluginHostManager(
            permissionStore: PluginPermissionStore(storageURL: root.appendingPathComponent("perm.json")),
            storageStore: PluginStorageStore(baseDirectory: root)
        )
        _ = try host.loadPlugin(from: dir, autoApprovePermissions: true)
        return host
    }
}
