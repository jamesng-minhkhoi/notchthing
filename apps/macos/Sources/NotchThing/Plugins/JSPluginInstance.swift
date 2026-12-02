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

/// Isolated per-plugin JavaScriptCore runtime implementing NotchThing Plugin Standard v2.0.
public final class JSPluginInstance: NotchPlugin {
    public let manifest: PluginManifest
    private let vm: JSVirtualMachine
    private let context: JSContext
    private let permissionStore: PluginPermissionStore
    private let capabilities: [any PluginCapabilityProvider]
    public var onNotify: ((PluginNotificationEvent) -> Void)?
    public var onLog: ((PluginLogEntry) -> Void)?
    public var onAsyncStateChange: (() -> Void)?

    public private(set) var consecutiveErrors: Int = 0
    public private(set) var isFaulted: Bool = false
    public private(set) var lastError: String?
    private static let faultThreshold = 3

    private var cachedCollapsed: CollapsedRender?
    private var hasCachedCollapsed = false
    private var cachedExpanded: NotchNode?
    private var hasCachedExpanded = false
    private var cachedCard: NotchNode?
    private var hasCachedCard = false

    public init(
        manifest: PluginManifest,
        source: String,
        permissionStore: PluginPermissionStore,
        storageStore: PluginStorageStore = PluginStorageStore(),
        capabilities: [any PluginCapabilityProvider] = DefaultPluginCapabilities.makeAll(),
        onLog: ((PluginLogEntry) -> Void)? = nil
    ) throws {
        self.manifest = manifest
        self.permissionStore = permissionStore
        self.capabilities = capabilities
        self.onLog = onLog
        self.vm = JSVirtualMachine()
        guard let ctx = JSContext(virtualMachine: vm) else {
            throw JSPluginError.failedToCreateContext
        }
        self.context = ctx

        var bootException: String?
        var isBooting = true
        let pluginId = manifest.id
        ctx.exceptionHandler = { [weak self] _, exception in
            let msg = exception?.toString() ?? "Unknown JS exception"
            if isBooting { bootException = msg }
            self?.recordRuntimeError(msg)
        }

        let notifyBridge: @convention(block) (String, String) -> Void = { [weak self] title, body in
            guard let self else { return }
            guard self.permissionStore.isAllowed(pluginId: pluginId, permission: .notifications) else { return }
            self.onNotify?(PluginNotificationEvent(pluginId: pluginId, title: title, body: body))
        }
        ctx.setObject(notifyBridge, forKeyedSubscript: "__ntHostNotify" as NSString)

        let asyncMutateBridge: @convention(block) () -> Void = { [weak self] in
            guard let self else { return }
            self.invalidateRenderCache()
            self.onAsyncStateChange?()
        }
        ctx.setObject(asyncMutateBridge, forKeyedSubscript: "__ntNotifyAsyncMutation" as NSString)

        for provider in capabilities {
            provider.install(
                into: ctx,
                manifest: manifest,
                permissionStore: permissionStore,
                storageStore: storageStore,
                onLog: { [weak self] entry in self?.onLog?(entry) }
            )
        }

        ctx.evaluateScript(Self.bootstrapScript)
        ctx.evaluateScript(source)
        isBooting = false

        if let err = bootException {
            throw JSPluginError.scriptException(err)
        }

        let registered = ctx.evaluateScript("Boolean(globalThis.__notchthingPlugin)")?.toBool() ?? false
        if !registered {
            throw JSPluginError.missingPluginRegistration
        }
        dispatchLifecycle("onMount")
    }

    public func teardown() {
        dispatchLifecycle("onUnmount")
        context.exceptionHandler = nil
        context.setObject(nil, forKeyedSubscript: "__ntHostNotify" as NSString)
        context.setObject(nil, forKeyedSubscript: "__ntNotifyAsyncMutation" as NSString)
        for provider in capabilities {
            provider.teardown(from: context)
        }
        invalidateRenderCache()
    }

    public func resetFault() {
        consecutiveErrors = 0
        isFaulted = false
        lastError = nil
        invalidateRenderCache()
    }

    private func recordRuntimeError(_ message: String) {
        consecutiveErrors += 1
        lastError = message
        onLog?(PluginLogEntry(pluginId: manifest.id, level: "error", message: message))
        if consecutiveErrors >= Self.faultThreshold && !isFaulted {
            isFaulted = true
            onLog?(PluginLogEntry(
                pluginId: manifest.id,
                level: "error",
                message: "Circuit breaker tripped after \(Self.faultThreshold) consecutive errors."
            ))
            invalidateRenderCache()
            onAsyncStateChange?()
        }
    }

    private static let executionBudgetSec: CFAbsoluteTime = 0.25

    private func evaluateBudgeted(_ script: String, label: String) -> JSValue? {
        let start = CFAbsoluteTimeGetCurrent()
        let result = context.evaluateScript(script)
        let elapsed = CFAbsoluteTimeGetCurrent() - start
        if elapsed > Self.executionBudgetSec {
            recordRuntimeError("Plugin exceeded \(Int(Self.executionBudgetSec * 1000))ms execution budget in \(label) (\(Int(elapsed * 1000))ms)")
        }
        return result
    }

    public func renderCollapsed() -> CollapsedRender? {
        guard !isFaulted else { return nil }
        if hasCachedCollapsed { return cachedCollapsed }
        let beforeErrors = consecutiveErrors
        guard let json = evaluateBudgeted("__ntRenderCollapsed()", label: "renderCollapsed")?.toString(),
              json != "null", json != "undefined",
              let data = json.data(using: .utf8) else {
            if consecutiveErrors == beforeErrors { consecutiveErrors = 0 }
            cachedCollapsed = nil; hasCachedCollapsed = true; return nil
        }
        if consecutiveErrors == beforeErrors { consecutiveErrors = 0 }
        let decoded = try? JSONDecoder().decode(CollapsedRender.self, from: data)
        cachedCollapsed = decoded; hasCachedCollapsed = true
        return decoded
    }

    public func renderExpanded() -> NotchNode? {
        guard !isFaulted else { return nil }
        if hasCachedExpanded { return cachedExpanded }
        let beforeErrors = consecutiveErrors
        guard let json = evaluateBudgeted("__ntRenderExpanded()", label: "renderExpanded")?.toString(),
              json != "null", json != "undefined",
              let data = json.data(using: .utf8) else {
            if consecutiveErrors == beforeErrors { consecutiveErrors = 0 }
            cachedExpanded = nil; hasCachedExpanded = true; return nil
        }
        if consecutiveErrors == beforeErrors { consecutiveErrors = 0 }
        let decoded = try? JSONDecoder().decode(NotchNode.self, from: data)
        cachedExpanded = decoded; hasCachedExpanded = true
        return decoded
    }

    public func renderCard() -> NotchNode? {
        guard !isFaulted else { return nil }
        if hasCachedCard { return cachedCard }
        let beforeErrors = consecutiveErrors
        guard let json = evaluateBudgeted("__ntRenderCard()", label: "renderCard")?.toString(),
              json != "null", json != "undefined",
              let data = json.data(using: .utf8) else {
            if consecutiveErrors == beforeErrors { consecutiveErrors = 0 }
            cachedCard = nil; hasCachedCard = true; return nil
        }
        if consecutiveErrors == beforeErrors { consecutiveErrors = 0 }
        let decoded = try? JSONDecoder().decode(NotchNode.self, from: data)
        cachedCard = decoded; hasCachedCard = true
        return decoded
    }

    @discardableResult
    public func dispatchTick() -> Bool {
        guard !isFaulted else { return false }
        let beforeErrors = consecutiveErrors
        let mutated = evaluateBudgeted("__ntDispatchTick()", label: "onTick")?.toBool() ?? false
        if consecutiveErrors == beforeErrors { consecutiveErrors = 0 }
        if mutated { invalidateRenderCache() }
        return mutated
    }

    public func dispatchAction(actionId: String, payloadJSON: String? = nil) {
        guard !isFaulted else { return }
        let escapedId = Self.jsStringLiteral(actionId)
        let payloadExpr = payloadJSON ?? "undefined"
        _ = evaluateBudgeted("__ntDispatchAction(\(escapedId), \(payloadExpr))", label: "onAction")
        invalidateRenderCache()
    }

    public func dispatchDrop(_ payload: PluginDropPayload) {
        guard !isFaulted else { return }
        guard let data = try? JSONEncoder().encode(payload),
              let json = String(data: data, encoding: .utf8) else { return }
        _ = context.evaluateScript("__ntDispatchDrop(\(json))")
        invalidateRenderCache()
    }

    public func dispatchMCP(toolName: String, argsJSON: String) -> String {
        guard !isFaulted else {
            return #"{"ok":false,"error":"Plugin paused by circuit breaker after repeated errors."}"#
        }
        guard permissionStore.isAllowed(pluginId: manifest.id, permission: .mcp) else {
            return #"{"ok":false,"error":"Permission 'mcp' not granted for plugin."}"#
        }
        let escapedTool = Self.jsStringLiteral(toolName)
        let result = context.evaluateScript("__ntDispatchMCP(\(escapedTool), \(argsJSON))")?.toString()
        invalidateRenderCache()
        return result ?? #"{"ok":false,"error":"No response from plugin"}"#
    }

    @discardableResult
    public func dispatchEvent(name: String, payloadJSON: String) -> Bool {
        guard !isFaulted else { return false }
        let escapedName = Self.jsStringLiteral(name)
        let beforeErrors = consecutiveErrors
        let mutated = context.evaluateScript("__ntDispatchEvent(\(escapedName), \(payloadJSON))")?.toBool() ?? false
        if consecutiveErrors == beforeErrors { consecutiveErrors = 0 }
        if mutated { invalidateRenderCache() }
        return mutated
    }

    @discardableResult
    public func dispatchKey(_ key: String) -> Bool {
        guard !isFaulted else { return false }
        let escapedKey = Self.jsStringLiteral(key)
        let handled = evaluateBudgeted("__ntDispatchKey(\(escapedKey))", label: "onKeyDown")?.toBool() ?? false
        if handled { invalidateRenderCache() }
        return handled
    }

    public func dispatchLifecycle(_ hook: String) {
        let escaped = Self.jsStringLiteral(hook)
        _ = context.evaluateScript("__ntDispatchLifecycle(\(escaped))")
        invalidateRenderCache()
    }

    private func invalidateRenderCache() {
        hasCachedCollapsed = false
        hasCachedExpanded = false
        hasCachedCard = false
    }

    private static func jsStringLiteral(_ str: String) -> String {
        guard let data = try? JSONEncoder().encode(str),
              let encoded = String(data: data, encoding: .utf8) else { return "\"\"" }
        return encoded
    }

    private static let bootstrapScript = """
    globalThis.__notchthingPlugin = null;
    globalThis.__ntState = {};
    globalThis.__ntDirty = false;
    globalThis.__ntFetchCallbacks = {};
    globalThis.__ntFetchSeq = 1;
    globalThis.__ntNotesCallbacks = {};
    globalThis.__ntNotesSeq = 1;
    function __ntResolveAsync(map, reqId, jsonStr, fallback) {
      var cb = map[reqId];
      delete map[reqId];
      if (cb) {
        var parsed = fallback;
        try { parsed = JSON.parse(jsonStr); } catch (e) {}
        cb(parsed);
        Promise.resolve().then(function() {
          if (globalThis.__ntDirty && typeof __ntNotifyAsyncMutation === "function") {
            globalThis.__ntDirty = false;
            __ntNotifyAsyncMutation();
          }
        });
      }
    }
    function __ntResolveFetch(reqId, jsonStr) {
      __ntResolveAsync(globalThis.__ntFetchCallbacks, reqId, jsonStr, { ok: false, status: 0, body: "Invalid response" });
    }
    function __ntResolveNotes(reqId, jsonStr) {
      __ntResolveAsync(globalThis.__ntNotesCallbacks, reqId, jsonStr, { ok: false, error: "Invalid notes response" });
    }
    globalThis.console = {
      log: function() { if (typeof __ntLog === "function") __ntLog("info", Array.prototype.slice.call(arguments).join(" ")); },
      warn: function() { if (typeof __ntLog === "function") __ntLog("warn", Array.prototype.slice.call(arguments).join(" ")); },
      error: function() { if (typeof __ntLog === "function") __ntLog("error", Array.prototype.slice.call(arguments).join(" ")); }
    };
    globalThis.definePlugin = function(def) {
      globalThis.__notchthingPlugin = def;
      globalThis.__ntState = Object.assign({}, def.initialState || {});
      return def;
    };
    globalThis.ui = {
      hstack: function(o, c) { return Object.assign({ type: "hstack", children: c || [] }, o || {}); },
      vstack: function(o, c) { return Object.assign({ type: "vstack", children: c || [] }, o || {}); },
      grid: function(o, c) { return Object.assign({ type: "grid", columns: 2, children: c || [] }, o || {}); },
      scroll: function(o, c) { return Object.assign({ type: "scroll", children: c || [] }, o || {}); },
      spacer: function(m) { return { type: "spacer", minLength: m }; },
      text: function(v, o) { return Object.assign({ type: "text", value: String(v) }, o || {}); },
      icon: function(s, o) {
        var sym = (o && o.tiled && String(s).indexOf("tile:") !== 0) ? ("tile:" + s) : s;
        return Object.assign({ type: "icon", sfSymbol: sym }, o || {});
      },
      brand: function(n, o) {
        var pfx = (o && o.tiled) ? "brand:tile:" : "brand:";
        return { type: "icon", sfSymbol: pfx + n, color: (o && o.color) || "primary", size: (o && o.size) || 12 };
      },
      status: function(k, o) { return { type: "icon", sfSymbol: "status:" + k, size: (o && o.size) || 13 }; },
      segmented: function(opts) {
        return {
          type: "hstack", align: "center", spacing: 6,
          children: (opts || []).map(function(o) {
            return { type: "button", label: o.label || "", style: o.active ? "primary" : "subtle", actionId: o.actionId };
          })
        };
      },
      orb: function(o) {
        var v = o && o.variant;
        var st = v === "amber_solid" ? "orb_amber_solid" : (v === "amber" ? "orb_amber" : "orb");
        return { type: "button", label: (o && o.label) || "", icon: o && o.icon, style: st, actionId: o && o.actionId, payload: o && o.payload };
      },
      image: function(s, o) { return Object.assign({ type: "image", src: s }, o || {}); },
      badge: function(l, o) { return Object.assign({ type: "badge", label: l }, o || {}); },
      progress: function(v, o) { return Object.assign({ type: "progress", value: Math.max(0, Math.min(1, Number(v) || 0)) }, o || {}); },
      ring: function(v, o) { return Object.assign({ type: "ring", value: Math.max(0, Math.min(1, Number(v) || 0)) }, o || {}); },
      ruler: function(v, o) { return Object.assign({ type: "ruler", value: Math.max(0, Math.min(1, Number(v) || 0)) }, o || {}); },
      slider: function(o) { return Object.assign({ type: "slider" }, o || {}); },
      toggle: function(o) { return Object.assign({ type: "toggle" }, o || {}); },
      input: function(o) { return Object.assign({ type: "input" }, o || {}); },
      waveform: function(a, c) { return { type: "waveform", active: Boolean(a), color: c || "green" }; },
      button: function(o) { return Object.assign({ type: "button", label: "" }, o || {}); },
      dropzone: function(l, a) { return { type: "dropzone", label: l, accepts: a || [] }; },
      heatmap: function(c, o) { return Object.assign({ type: "heatmap", cells: c || [] }, o || {}); },
      pager: function(cnt, idx, o) { return Object.assign({ type: "pager", count: cnt || 0, activeIndex: idx || 0 }, o || {}); },
      fileTiles: function(f, o) { return Object.assign({ type: "file_tiles", files: f || [] }, o || {}); },
      mosaic: function(it, o) { return Object.assign({ type: "mosaic", items: it || [] }, o || {}); },
      deck: function(it, idx, o) { return Object.assign({ type: "deck", items: it || [], activeIndex: idx || 0 }, o || {}); }
    };
    function __ntMakeCtx() {
      return {
        get state() { return globalThis.__ntState; },
        get preferences() { return typeof __ntGetPrefs === "function" ? JSON.parse(__ntGetPrefs()) : {}; },
        storage: {
          get: function(k) { return typeof __ntStorageGet === "function" ? JSON.parse(__ntStorageGet(String(k))) : null; },
          set: function(k, v) { if (typeof __ntStorageSet === "function") __ntStorageSet(String(k), JSON.stringify(v)); },
          delete: function(k) { if (typeof __ntStorageDelete === "function") __ntStorageDelete(String(k)); }
        },
        clipboard: {
          readText: function() { return typeof __ntClipboardRead === "function" ? __ntClipboardRead() : null; },
          writeText: function(t) { return typeof __ntClipboardWrite === "function" ? Boolean(__ntClipboardWrite(String(t))) : false; },
          pasteToActiveApp: function(t) { return typeof __ntClipboardPaste === "function" ? Boolean(__ntClipboardPaste(String(t))) : false; }
        },
        setState: function(patch) {
          globalThis.__ntState = Object.assign({}, globalThis.__ntState, patch || {});
          globalThis.__ntDirty = true;
        },
        notify: function(t, b) { __ntHostNotify(String(t || ""), String(b || "")); },
        openURL: function(u) { return typeof __ntOpenURL === "function" ? Boolean(__ntOpenURL(String(u))) : false; },
        fetch: function(u, o) {
          return new Promise(function(resolve) {
            if (typeof __ntFetchAsync !== "function") {
              resolve({ ok: false, status: 403, body: "Network disabled" });
              return;
            }
            var id = globalThis.__ntFetchSeq++;
            globalThis.__ntFetchCallbacks[id] = resolve;
            __ntFetchAsync(
              id,
              String(u),
              String((o && o.method) || "GET"),
              JSON.stringify((o && o.headers) || {}),
              (o && o.body != null) ? String(o.body) : ""
            );
          });
        },
        log: function(m) { if (typeof __ntLog === "function") __ntLog("info", String(m)); },
        notes: {
          list: function(o) { return __ntCallNotes("list", o || {}); },
          create: function(o) { return __ntCallNotes("create", o || {}); },
          open: function(id) { return __ntCallNotes("open", { id: String(id || "") }); },
          delete: function(id) { return __ntCallNotes("delete", { id: String(id || "") }); }
        },
        files: {
          open: function(p) { return typeof __ntFileOp === "function" ? Boolean(__ntFileOp("open", String(p || ""))) : false; },
          quickLook: function(p) { return typeof __ntFileOp === "function" ? Boolean(__ntFileOp("quickLook", String(p || ""))) : false; },
          share: function(p) { return typeof __ntFileOp === "function" ? Boolean(__ntFileOp("share", String(p || ""))) : false; }
        }
      };
    }
    function __ntCallNotes(op, payload) {
      return new Promise(function(resolve) {
        if (typeof __ntNotesAsync !== "function") {
          resolve({ ok: false, error: "Notes capability unavailable" });
          return;
        }
        var id = globalThis.__ntNotesSeq++;
        globalThis.__ntNotesCallbacks[id] = resolve;
        __ntNotesAsync(id, String(op), JSON.stringify(payload || {}));
      });
    }
    function __ntRenderCollapsed() {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.renderCollapsed !== "function") return "null";
      var r = p.renderCollapsed(globalThis.__ntState, __ntMakeCtx());
      return r ? JSON.stringify(r) : "null";
    }
    function __ntRenderExpanded() {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.renderExpanded !== "function") return "null";
      var r = p.renderExpanded(globalThis.__ntState, __ntMakeCtx());
      return r ? JSON.stringify(r) : "null";
    }
    function __ntRenderCard() {
      var p = globalThis.__notchthingPlugin;
      if (!p) return "null";
      var fn = typeof p.renderCard === "function" ? p.renderCard : p.renderExpanded;
      if (typeof fn !== "function") return "null";
      var r = fn.call(p, globalThis.__ntState, __ntMakeCtx());
      return r ? JSON.stringify(r) : "null";
    }
    function __ntDispatchTick() {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.onTick !== "function") return false;
      globalThis.__ntDirty = false;
      p.onTick(__ntMakeCtx());
      return Boolean(globalThis.__ntDirty);
    }
    function __ntDispatchAction(id, payload) {
      var p = globalThis.__notchthingPlugin;
      if (p && typeof p.onAction === "function") p.onAction(id, payload, __ntMakeCtx());
    }
    function __ntDispatchDrop(payload) {
      var p = globalThis.__notchthingPlugin;
      if (p && typeof p.onDrop === "function") p.onDrop(payload, __ntMakeCtx());
    }
    function __ntDispatchKey(key) {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.onKeyDown !== "function") return false;
      return Boolean(p.onKeyDown(key, __ntMakeCtx()));
    }
    function __ntDispatchMCP(toolName, args) {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.onMCP !== "function") return JSON.stringify({ ok: false, error: "No onMCP handler" });
      var out = p.onMCP(toolName, args || {}, __ntMakeCtx());
      return JSON.stringify(out === undefined ? { ok: true } : out);
    }
    function __ntDispatchEvent(name, payload) {
      var p = globalThis.__notchthingPlugin;
      if (!p || typeof p.onEvent !== "function") return false;
      globalThis.__ntDirty = false;
      p.onEvent(name, payload, __ntMakeCtx());
      return Boolean(globalThis.__ntDirty);
    }
    function __ntDispatchLifecycle(hook) {
      var p = globalThis.__notchthingPlugin;
      if (p && typeof p[hook] === "function") p[hook](__ntMakeCtx());
    }
    """
}
