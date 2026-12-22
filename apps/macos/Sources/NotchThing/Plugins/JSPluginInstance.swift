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
    public private(set) var cardError: String?
    public private(set) var expandedError: String?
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

        ctx.evaluateScript(JSPluginBootstrap.script)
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
        onNotify = nil
        onLog = nil
        onAsyncStateChange = nil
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
        defer { expandedError = consecutiveErrors > beforeErrors ? lastError : nil }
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
        defer { cardError = consecutiveErrors > beforeErrors ? lastError : nil }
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
        let beforeErrors = consecutiveErrors
        _ = evaluateBudgeted("__ntDispatchAction(\(escapedId), \(payloadExpr))", label: "onAction")
        if consecutiveErrors == beforeErrors { consecutiveErrors = 0 }
        invalidateRenderCache()
    }

    public func dispatchDrop(_ payload: PluginDropPayload) {
        guard !isFaulted else { return }
        guard let data = try? JSONEncoder().encode(payload),
              let json = String(data: data, encoding: .utf8) else { return }
        let beforeErrors = consecutiveErrors
        _ = evaluateBudgeted("__ntDispatchDrop(\(json))", label: "onDrop")
        if consecutiveErrors == beforeErrors { consecutiveErrors = 0 }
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
        let beforeErrors = consecutiveErrors
        let result = evaluateBudgeted("__ntDispatchMCP(\(escapedTool), \(argsJSON))", label: "onMCP")?.toString()
        if consecutiveErrors == beforeErrors { consecutiveErrors = 0 }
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
        let beforeErrors = consecutiveErrors
        let handled = evaluateBudgeted("__ntDispatchKey(\(escapedKey))", label: "onKeyDown")?.toBool() ?? false
        if consecutiveErrors == beforeErrors { consecutiveErrors = 0 }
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
}
