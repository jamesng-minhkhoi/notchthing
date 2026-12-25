import Foundation
import Testing
@testable import NotchThing

/// Runs a shipped plugin in the app's own JavaScript engine with a clock the test controls.
/// It is given storage only, so nothing here can reach the person's Notes, clipboard or files.
final class PluginRig {
    /// Set `NT_PLUGINS_DIR` to run the same tests against another copy of the plugins.
    private static let plugins = ProcessInfo.processInfo.environment["NT_PLUGINS_DIR"].map { URL(fileURLWithPath: $0) }
        ?? URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../../../plugins").standardizedFileURL

    let plugin: JSPluginInstance
    let store: PluginStorageStore
    let id: String
    var alerts: [PluginNotificationEvent] = []

    /// Pass the `store` of an earlier rig to test a restart.
    init(_ name: String, store: PluginStorageStore = PluginStorageStore(), now: Date? = nil, prefs: [String: AnyCodableValue] = [:], stored: [String: String] = [:], setup: String = "") throws {
        let dir = Self.plugins.appendingPathComponent(name)
        let manifest = try JSONDecoder().decode(PluginManifest.self, from: Data(contentsOf: dir.appendingPathComponent("manifest.json")))
        let permissions = PluginPermissionStore()
        permissions.approve(pluginId: manifest.id, permissions: [.notifications, .mcp])
        for (key, value) in prefs { store.setPreference(pluginId: manifest.id, key: key, value: value) }
        for (key, json) in stored {
            store.setValue(pluginId: manifest.id, key: key, value: try JSONDecoder().decode(AnyCodableValue.self, from: Data(json.utf8)))
        }
        let start = (now ?? Date()).timeIntervalSince1970 * 1000
        let source = try String(contentsOf: dir.appendingPathComponent("plugin.js"), encoding: .utf8)
        plugin = try JSPluginInstance(
            manifest: manifest, source: Self.prelude(start) + setup + "\n" + source,
            permissionStore: permissions, storageStore: store, capabilities: [StorageCapabilityProvider()]
        )
        self.store = store
        id = manifest.id
        plugin.onNotify = { [weak self] in self?.alerts.append($0) }
    }

    private static func prelude(_ start: Double) -> String {
        """
        var __now = \(start), __calls = [], __clip = [], __reply = {};
        Date = (function (Real) {
          return class extends Real {
            constructor(...a) { if (a.length) super(...a); else super(__now); }
            static now() { return __now; }
          };
        })(Date);
        __ntClipboardWrite = function (t) { __clip.push(t); return true; };
        __ntFileOp = function (op, path) { __calls.push(op + " " + path); return true; };
        __ntNotesAsync = function (id, op, json) {
          __calls.push(op + " " + json);
          var r = __reply[op] || { ok: true };
          Promise.resolve().then(function () { __ntResolveNotes(id, JSON.stringify(r)); });
        };
        definePlugin = (function (real) {
          return function (def) {
            var act = def.onAction;
            def.onAction = function (id, p, ctx) {
              if (id === "__js") return ctx.storage.set("__out", JSON.stringify(eval(p.code)) || "undefined");
              if (act) return act.call(def, id, p, ctx);
            };
            return real(def);
          };
        })(definePlugin);

        """
    }

    /// Evaluates `code` with `ctx` in scope and returns it as JSON.
    @discardableResult
    func js(_ code: String) -> String {
        let payload = (try? JSONEncoder().encode(["code": code])).flatMap { String(data: $0, encoding: .utf8) }
        plugin.dispatchAction(actionId: "__js", payloadJSON: payload)
        guard case .string(let out) = store.getValue(pluginId: id, key: "__out") else { return "" }
        return out
    }

    func act(_ action: String, _ payload: String? = nil) { plugin.dispatchAction(actionId: action, payloadJSON: payload) }
    func event(_ name: String, _ payload: String = "{}") { plugin.dispatchEvent(name: name, payloadJSON: payload) }

    /// Moves the clock and lets the plugin notice.
    func wait(_ seconds: Double) {
        js("__now += \(seconds * 1000)")
        plugin.dispatchTick()
    }

    var page: String { Self.json(plugin.renderExpanded()) }
    var card: String { Self.json(plugin.renderCard()) }
    var closed: String {
        guard let render = plugin.renderCollapsed() else { return "" }
        return Self.json(render.left) + Self.json(render.right)
    }

    private static func json(_ node: NotchNode?) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return node.flatMap { try? encoder.encode($0) }.flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }
}
