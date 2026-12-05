import Foundation
import Testing
@testable import NotchThing

@Suite("SettingsPinning")
struct SettingsPinningTests {
    private func pluginDir(_ name: String) -> URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("plugins")
            .appendingPathComponent(name)
    }

    private func loadedHost() throws -> (PluginHostManager, String, String) {
        let host = PluginHostManager()
        let habits = try host.loadPlugin(from: pluginDir("habit-tracker"), autoApprovePermissions: true)
        let pocket = try host.loadPlugin(from: pluginDir("file-shelf"), autoApprovePermissions: true)
        host.pinnedLeftPluginId = nil
        host.pinnedRightPluginId = nil
        host.collapsedMode = .smartPriority
        return (host, habits.id, pocket.id)
    }

    @Test("Dropping on a wing pins that side and switches to userPinned")
    func pinSetsSideAndMode() throws {
        let (host, habits, _) = try loadedHost()
        #expect(SettingsPinning.pin(habits, to: .right, in: host))
        #expect(host.pinnedRightPluginId == habits)
        #expect(host.collapsedMode == .userPinned)
        #expect(SettingsPinning.placement(for: habits, in: host).text == "Pinned right")
        #expect(SettingsPinning.placement(for: habits, in: host).isPinned)
    }

    @Test("Pinning the same plugin to the other side moves it instead of duplicating")
    func pinMovesBetweenSides() throws {
        let (host, habits, pocket) = try loadedHost()
        SettingsPinning.pin(pocket, to: .left, in: host)
        SettingsPinning.pin(pocket, to: .right, in: host)
        #expect(host.pinnedLeftPluginId == nil)
        #expect(host.pinnedRightPluginId == pocket)
        SettingsPinning.pin(habits, to: .left, in: host)
        #expect(host.pinnedLeftPluginId == habits)
        #expect(host.pinnedRightPluginId == pocket)
    }

    @Test("Foreign text drops and unloaded plugins are ignored")
    func pinRejectsUnknownIds() throws {
        let (host, _, _) = try loadedHost()
        #expect(SettingsPinning.pin("https://example.com", to: .left, in: host) == false)
        #expect(host.pinnedLeftPluginId == nil)
        #expect(host.collapsedMode == .smartPriority)
    }

    @Test("Tray drop / Not pinned unpins only a pinned plugin; labels fall back to mode")
    func unpinAndModeLabels() throws {
        let (host, habits, pocket) = try loadedHost()
        #expect(SettingsPinning.unpin(habits, in: host) == false)
        SettingsPinning.pin(habits, to: .left, in: host)
        #expect(SettingsPinning.unpin(habits, in: host))
        #expect(host.pinnedLeftPluginId == nil)
        #expect(SettingsPinning.placement(for: habits, in: host).text == "Not pinned")
        host.collapsedMode = .smartPriority
        #expect(SettingsPinning.placement(for: pocket, in: host).text == "Automatic")
        host.collapsedMode = .autoCycle
        #expect(SettingsPinning.placement(for: pocket, in: host).text == "Rotating")
    }

    @Test("Drag-in-flight is the OR of every drop zone; targeted side follows the wing")
    func dragStateDerivation() {
        var drag = PinDragState()
        #expect(drag.inFlight == false && drag.targetedSide == nil)
        drag.stage = true
        #expect(drag.inFlight && drag.targetedSide == nil)
        drag.stage = false
        drag.right = true
        #expect(drag.inFlight && drag.targetedSide == .right)
        drag.right = false
        drag.tray = true
        #expect(drag.inFlight && drag.targetedSide == nil)
    }
}
