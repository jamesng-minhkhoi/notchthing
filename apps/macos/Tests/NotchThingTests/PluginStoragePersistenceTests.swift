import Foundation
import Testing
@testable import NotchThing

/// Regression: `ctx.storage.set` with arrays/objects was persisted as `null`, so plugin lists
/// (File Shelf items, habits, notes) were lost on every relaunch, including app updates.
@Suite("PluginStoragePersistence")
struct PluginStoragePersistenceTests {
    private static let manifest = """
    {
      "id": "com.test.storage", "name": "Storage Test", "shortName": "Store", "icon": "tray",
      "version": "1.0.0", "minHostVersion": "2.0.0", "author": "test",
      "repository": "https://example.com", "description": "Storage round-trip",
      "entry": "plugin.js", "permissions": []
    }
    """

    private static let pluginJS = """
    definePlugin({
      initialState: { dump: "" },
      onMount(ctx) {
        ctx.setState({ dump: JSON.stringify([ctx.storage.get("items"), ctx.storage.get("meta"), ctx.storage.get("empty")]) });
      },
      renderCollapsed() { return null; },
      renderExpanded(state) { return ui.text(state.dump); },
      onAction(id, payload, ctx) {
        if (id === "save") {
          ctx.storage.set("items", [{ id: "a", name: "Read", done: true, days: [1, 2, 3], note: null }, { id: "b", name: "Run", done: false, days: [] }]);
          ctx.storage.set("meta", { viewMode: "list", count: 2, nested: { tags: ["x", "y"] } });
          ctx.storage.set("empty", []);
        }
      }
    });
    """

    @Test("Arrays and objects in plugin storage survive a relaunch")
    func arraysAndObjectsPersistAcrossRelaunch() throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }
        try Self.manifest.write(to: tmpDir.appendingPathComponent("manifest.json"), atomically: true, encoding: .utf8)
        try Self.pluginJS.write(to: tmpDir.appendingPathComponent("plugin.js"), atomically: true, encoding: .utf8)

        let host = PluginHostManager(storageStore: PluginStorageStore(baseDirectory: tmpDir))
        let loaded = try host.loadPlugin(from: tmpDir, autoApprovePermissions: true)
        host.dispatchAction(pluginId: loaded.id, actionId: "save")

        let host2 = PluginHostManager(storageStore: PluginStorageStore(baseDirectory: tmpDir))
        let reloaded = try host2.loadPlugin(from: tmpDir, autoApprovePermissions: true)
        guard case let .text(dump, _, _, _, _, _) = host2.renderExpanded(pluginId: reloaded.id),
              let data = dump.data(using: .utf8),
              let decoded = try JSONSerialization.jsonObject(with: data) as? [Any] else {
            Issue.record("Expected text node with JSON dump")
            return
        }
        let expected: [Any] = [
            [["id": "a", "name": "Read", "done": true, "days": [1, 2, 3], "note": NSNull()],
             ["id": "b", "name": "Run", "done": false, "days": [Any]()]],
            ["viewMode": "list", "count": 2, "nested": ["tags": ["x", "y"]]],
            [Any]()
        ]
        #expect(NSArray(array: decoded).isEqual(to: expected))
    }

    @Test("AnyCodableValue keeps bools distinct from numbers inside containers")
    func boolNumberDistinction() throws {
        let json = #"{"flags":[true,0,1,false],"n":1.5}"#
        let value = try JSONDecoder().decode(AnyCodableValue.self, from: Data(json.utf8))
        #expect(value == .object(["flags": .array([.bool(true), .number(0), .number(1), .bool(false)]), "n": .number(1.5)]))
        let roundTrip = try JSONDecoder().decode(AnyCodableValue.self, from: JSONEncoder().encode(value))
        #expect(roundTrip == value)
    }
}
