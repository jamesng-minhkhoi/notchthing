import Foundation
import JavaScriptCore

public enum JSPluginError: Error, LocalizedError {
    case failedToCreateContext
    case scriptException(String)
    case missingPluginRegistration

    public var errorDescription: String? {
        switch self {
        case .failedToCreateContext: return "Failed to initialize JavaScriptCore sandbox."
        case .scriptException(let msg): return "Plugin JS error: \(msg)"
        case .missingPluginRegistration: return "Plugin did not call definePlugin(...)."
        }
    }
}

/// Isolated per-plugin JavaScriptCore runtime implementing NotchThing Plugin Standard v1.0.
public final class JSPluginInstance {
    public let manifest: PluginManifest
    private let vm: JSVirtualMachine
    private let context: JSContext
    private let permissionStore: PluginPermissionStore
    public var onNotify: ((PluginNotificationEvent) -> Void)?

    private var cachedCollapsed: CollapsedRender?
    private var hasCachedCollapsed = false
    private var cachedExpanded: NotchNode?
    private var hasCachedExpanded = false

    public init(
        manifest: PluginManifest,
        source: String,
        permissionStore: PluginPermissionStore
    ) throws {
        self.manifest = manifest
        self.permissionStore = permissionStore
        self.vm = JSVirtualMachine()
        guard let ctx = JSContext(virtualMachine: vm) else {
            throw JSPluginError.failedToCreateContext
        }
        self.context = ctx

        var lastException: String?
        ctx.exceptionHandler = { _, exception in
            lastException = exception?.toString() ?? "Unknown JS exception"
        }

        // Inject permission-gated host notification bridge
        let pluginId = manifest.id
        let notifyBridge: @convention(block) (String, String) -> Void = { [weak self] title, body in
            guard let self else { return }
            guard self.permissionStore.isAllowed(pluginId: pluginId, permission: .notifications) else {
                return
            }
            self.onNotify?(PluginNotificationEvent(pluginId: pluginId, title: title, body: body))
        }
        ctx.setObject(notifyBridge, forKeyedSubscript: "__ntHostNotify" as NSString)

        // Bootstrap SDK globals (`definePlugin`, `ui.*`, state management)
        ctx.evaluateScript(Self.bootstrapScript)
        ctx.evaluateScript(source)

        if let err = lastException {
            throw JSPluginError.scriptException(err)
        }

        let registered = ctx.evaluateScript("Boolean(globalThis.__notchthingPlugin)")?.toBool() ?? false
        if !registered {
            throw JSPluginError.missingPluginRegistration
        }
    }

    public func teardown() {
        context.exceptionHandler = nil
        context.setObject(nil, forKeyedSubscript: "__ntHostNotify" as NSString)
        invalidateRenderCache()
    }

    public func renderCollapsed() -> CollapsedRender? {
        if hasCachedCollapsed { return cachedCollapsed }
        guard let json = context.evaluateScript("__ntRenderCollapsed()")?.toString(),
              json != "null", json != "undefined",
              let data = json.data(using: .utf8) else {
            cachedCollapsed = nil
            hasCachedCollapsed = true
            return nil
        }
        let decoded = try? JSONDecoder().decode(CollapsedRender.self, from: data)
        cachedCollapsed = decoded
        hasCachedCollapsed = true
        return decoded
    }

    public func renderExpanded() -> NotchNode? {
        if hasCachedExpanded { return cachedExpanded }
        guard let json = context.evaluateScript("__ntRenderExpanded()")?.toString(),
              json != "null", json != "undefined",
              let data = json.data(using: .utf8) else {
            cachedExpanded = nil
            hasCachedExpanded = true
            return nil
        }
        let decoded = try? JSONDecoder().decode(NotchNode.self, from: data)
        cachedExpanded = decoded
        hasCachedExpanded = true
        return decoded
    }

    /// Returns `true` only if the plugin actually mutated state during this tick (prevents idle redraw storms).
    @discardableResult
    public func dispatchTick() -> Bool {
        let mutated = context.evaluateScript("__ntDispatchTick()")?.toBool() ?? false
        if mutated { invalidateRenderCache() }
        return mutated
    }

    public func dispatchAction(actionId: String, payloadJSON: String? = nil) {
        let escapedId = Self.jsStringLiteral(actionId)
        let payloadExpr = payloadJSON ?? "undefined"
        _ = context.evaluateScript("__ntDispatchAction(\(escapedId), \(payloadExpr))")
        invalidateRenderCache()
    }

    public func dispatchDrop(_ payload: PluginDropPayload) {
        guard let data = try? JSONEncoder().encode(payload),
              let json = String(data: data, encoding: .utf8) else { return }
        _ = context.evaluateScript("__ntDispatchDrop(\(json))")
        invalidateRenderCache()
    }

    public func dispatchMCP(toolName: String, argsJSON: String) -> String {
        guard permissionStore.isAllowed(pluginId: manifest.id, permission: .mcp) else {
            return #"{"ok":false,"error":"Permission 'mcp' not granted for plugin."}"#
        }
        let escapedTool = Self.jsStringLiteral(toolName)
        let result = context.evaluateScript("__ntDispatchMCP(\(escapedTool), \(argsJSON))")?.toString()
        invalidateRenderCache()
        return result ?? #"{"ok":false,"error":"No response from plugin"}"#
    }

    private func invalidateRenderCache() {
        hasCachedCollapsed = false
        hasCachedExpanded = false
    }

    private static func jsStringLiteral(_ str: String) -> String {
        guard let data = try? JSONEncoder().encode(str),
              let encoded = String(data: data, encoding: .utf8) else {
            return "\"\""
        }
        return encoded
    }

    private static let bootstrapScript = """
    globalThis.__notchthingPlugin = null;
    globalThis.__ntState = {};

    globalThis.definePlugin = function(def) {
      globalThis.__notchthingPlugin = def;
      globalThis.__ntState = Object.assign({}, def.initialState || {});
      return def;
    };

    globalThis.ui = {
      hstack: function(opts, children) { return Object.assign({ type: "hstack", children: children || [] }, opts || {}); },
      vstack: function(opts, children) { return Object.assign({ type: "vstack", children: children || [] }, opts || {}); },
      spacer: function(minLength) { return { type: "spacer", minLength: minLength }; },
      text: function(value, opts) { return Object.assign({ type: "text", value: String(value) }, opts || {}); },
      icon: function(sfSymbol, opts) { return Object.assign({ type: "icon", sfSymbol: sfSymbol }, opts || {}); },
      image: function(src, opts) { return Object.assign({ type: "image", src: src }, opts || {}); },
      badge: function(label, opts) { return Object.assign({ type: "badge", label: label }, opts || {}); },
      progress: function(value, opts) { return Object.assign({ type: "progress", value: Math.max(0, Math.min(1, Number(value) || 0)) }, opts || {}); },
      waveform: function(active, color) { return { type: "waveform", active: Boolean(active), color: color || "green" }; },
      button: function(opts) { return Object.assign({ type: "button" }, opts || {}); },
      dropzone: function(label, accepts) { return { type: "dropzone", label: label, accepts: accepts || [] }; }
    };

    globalThis.__ntDirty = false;
    function __ntMakeCtx() {
      return {
        get state() { return globalThis.__ntState; },
        setState: function(patch) {
          globalThis.__ntState = Object.assign({}, globalThis.__ntState, patch || {});
          globalThis.__ntDirty = true;
        },
        notify: function(title, body) {
          __ntHostNotify(String(title || ""), String(body || ""));
        }
      };
    }

    function __ntRenderCollapsed() {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.renderCollapsed !== "function") return "null";
      var res = p.renderCollapsed(globalThis.__ntState);
      return res ? JSON.stringify(res) : "null";
    }

    function __ntRenderExpanded() {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.renderExpanded !== "function") return "null";
      var res = p.renderExpanded(globalThis.__ntState);
      return res ? JSON.stringify(res) : "null";
    }

    function __ntDispatchTick() {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.onTick !== "function") return false;
      globalThis.__ntDirty = false;
      p.onTick(__ntMakeCtx());
      return Boolean(globalThis.__ntDirty);
    }

    function __ntDispatchAction(actionId, payload) {
      var p = globalThis.__notchthingPlugin;
      if (p && typeof p.onAction === "function") p.onAction(actionId, payload, __ntMakeCtx());
    }

    function __ntDispatchDrop(payload) {
      var p = globalThis.__notchthingPlugin;
      if (p && typeof p.onDrop === "function") p.onDrop(payload, __ntMakeCtx());
    }

    function __ntDispatchMCP(toolName, args) {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.onMCP !== "function") return JSON.stringify({ ok: false, error: "Plugin has no onMCP handler" });
      var out = p.onMCP(toolName, args || {}, __ntMakeCtx());
      return JSON.stringify(out === undefined ? { ok: true } : out);
    }
    """
}
