import Foundation
import Observation

public enum PluginHostError: Error, LocalizedError {
    case incompatibleHostVersion(required: String, current: String)

    public var errorDescription: String? {
        switch self {
        case let .incompatibleHostVersion(required, current):
            return "Plugin requires NotchThing \(required) or newer (current: \(current))."
        }
    }
}

@Observable
public final class PluginHostManager {
    public private(set) var manifests: [PluginManifest] = []
    public private(set) var renderRevision: Int = 0
    public private(set) var recentNotifications: [PluginNotificationEvent] = []
    public private(set) var devLogs: [PluginLogEntry] = []
    public var onNotification: ((PluginNotificationEvent) -> Void)?

    public var collapsedMode: CollapsedSlotMode = .smartPriority {
        didSet { UserDefaults.standard.set(collapsedMode.rawValue, forKey: "nt.collapsedMode") }
    }
    public var pinnedLeftPluginId: String? {
        didSet { UserDefaults.standard.set(pinnedLeftPluginId, forKey: "nt.pinnedLeftPluginId") }
    }
    public var pinnedRightPluginId: String? {
        didSet { UserDefaults.standard.set(pinnedRightPluginId, forKey: "nt.pinnedRightPluginId") }
    }
    public var carouselIndex: Int = 0

    public let permissionStore: PluginPermissionStore
    public let storageStore: PluginStorageStore
    private var instances: [String: any NotchPlugin] = [:]
    private var lastProcessSignatures: [String: String] = [:]

    public init(
        permissionStore: PluginPermissionStore = PluginPermissionStore(),
        storageStore: PluginStorageStore = PluginStorageStore(),
        restorePreferences: Bool = false
    ) {
        self.permissionStore = permissionStore
        self.storageStore = storageStore
        if restorePreferences {
            if let raw = UserDefaults.standard.string(forKey: "nt.collapsedMode"),
               let mode = CollapsedSlotMode(rawValue: raw) {
                self.collapsedMode = mode
            }
            self.pinnedLeftPluginId = UserDefaults.standard.string(forKey: "nt.pinnedLeftPluginId")
            self.pinnedRightPluginId = UserDefaults.standard.string(forKey: "nt.pinnedRightPluginId")
        }
    }

    public func clearDevLogs() {
        devLogs.removeAll()
    }

    public static let currentHostVersion: String = {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.4.0"
    }()

    public func loadPlugin(from directoryURL: URL, autoApprovePermissions: Bool = false) throws -> PluginManifest {
        let manifestURL = directoryURL.appendingPathComponent("manifest.json")
        let manifestData = try Data(contentsOf: manifestURL)
        let manifest = try JSONDecoder().decode(PluginManifest.self, from: manifestData)

        if PluginInstallerService.isNewerVersion(manifest.minHostVersion, than: Self.currentHostVersion) {
            throw PluginHostError.incompatibleHostVersion(required: manifest.minHostVersion, current: Self.currentHostVersion)
        }

        if autoApprovePermissions {
            permissionStore.approve(pluginId: manifest.id, permissions: manifest.permissions)
        }

        let entryURL = directoryURL.appendingPathComponent(manifest.entry)
        let source = try String(contentsOf: entryURL, encoding: .utf8)
        instances[manifest.id]?.teardown()
        let instance = try JSPluginInstance(
            manifest: manifest,
            source: source,
            permissionStore: permissionStore,
            storageStore: storageStore,
            onLog: { [weak self] entry in
                guard let self else { return }
                self.devLogs.append(entry)
                if self.devLogs.count > 80 {
                    self.devLogs.removeFirst(self.devLogs.count - 80)
                }
            }
        )
        instance.onNotify = { [weak self] event in
            guard let self else { return }
            self.recentNotifications.append(event)
            if self.recentNotifications.count > 25 {
                self.recentNotifications.removeFirst(self.recentNotifications.count - 25)
            }
            self.onNotification?(event)
        }
        instance.onAsyncStateChange = { [weak self] in
            self?.renderRevision += 1
        }

        instances[manifest.id] = instance
        if let existingIndex = manifests.firstIndex(where: { $0.id == manifest.id }) {
            manifests[existingIndex] = manifest
        } else {
            manifests.append(manifest)
        }
        renderRevision += 1
        return manifest
    }

    public func faultInfo(pluginId: String) -> String? {
        guard let instance = instances[pluginId], instance.isFaulted else { return nil }
        return instance.lastError ?? "Plugin paused after repeated errors."
    }

    public func resetFault(pluginId: String) {
        instances[pluginId]?.resetFault()
        renderRevision += 1
    }

    public func unloadPlugin(id: String) {
        instances[id]?.teardown()
        instances.removeValue(forKey: id)
        manifests.removeAll { $0.id == id }
        renderRevision += 1
    }

    public func renderExpanded(pluginId: String) -> NotchNode? {
        instances[pluginId]?.renderExpanded()
    }

    public func renderCard(pluginId: String) -> NotchNode? {
        instances[pluginId]?.renderCard()
    }

    public func dispatchAction(pluginId: String, actionId: String, payloadJSON: String? = nil) {
        instances[pluginId]?.dispatchAction(actionId: actionId, payloadJSON: payloadJSON)
        renderRevision += 1
    }

    public func tickAll() {
        var anyMutated = false
        for instance in instances.values {
            if instance.dispatchTick() {
                anyMutated = true
            }
        }
        if anyMutated {
            renderRevision += 1
        }
    }

    /// Smart Drop Router: routes dropped payload to the first enabled plugin claiming that DropType.
    @discardableResult
    public func routeDrop(_ payload: PluginDropPayload) -> String? {
        guard let target = manifests.first(where: { ($0.dropTypes ?? []).contains(payload.kind) }),
              let instance = instances[target.id] else {
            return nil
        }
        instance.dispatchDrop(payload)
        renderRevision += 1
        return target.id
    }

    /// Routes an MCP tool call to the plugin declaring that tool (or explicit pluginId).
    public func callMCPTool(pluginId: String? = nil, toolName: String, argsJSON: String) -> String {
        let targetId: String?
        if let explicit = pluginId {
            targetId = explicit
        } else {
            targetId = manifests.first { manifest in
                manifest.mcpTools?.contains(where: { $0.name == toolName }) ?? false
            }?.id
        }
        guard let id = targetId, let instance = instances[id] else {
            return #"{"ok":false,"error":"No enabled plugin handles tool."}"#
        }
        let result = instance.dispatchMCP(toolName: toolName, argsJSON: argsJSON)
        renderRevision += 1
        return result
    }

    /// Resolves collapsed notch left/right ear nodes according to user's CollapsedSlotMode.
    public func resolveCollapsedSlots() -> CollapsedRender? {
        let active: [(id: String, render: CollapsedRender)] = manifests.compactMap { m in
            guard let r = instances[m.id]?.renderCollapsed() else { return nil }
            return (m.id, r)
        }
        guard !active.isEmpty else { return nil }

        switch collapsedMode {
        case .smartPriority:
            let sorted = active.sorted {
                ($0.render.priority ?? 0) > ($1.render.priority ?? 0)
            }
            let primary = sorted[0].render
            return CollapsedRender(
                left: primary.left ?? sorted.compactMap(\.render.left).first,
                right: primary.right ?? sorted.compactMap(\.render.right).first,
                priority: primary.priority
            )
        case .userPinned:
            let leftNode = pinnedLeftPluginId.flatMap { id in
                active.first(where: { $0.id == id })?.render.left
            } ?? active.first?.render.left
            let rightNode = pinnedRightPluginId.flatMap { id in
                active.first(where: { $0.id == id })?.render.right
            } ?? active.first?.render.right
            return CollapsedRender(left: leftNode, right: rightNode, priority: nil)
        case .autoCycle:
            let current = active[carouselIndex % active.count].render
            return current
        }
    }

    public func activeAccentColor(for pluginId: String) -> NotchColorToken? {
        instances[pluginId]?.renderCollapsed()?.accentColor
    }

    public func collapsedRender(for pluginId: String) -> CollapsedRender? {
        instances[pluginId]?.renderCollapsed()
    }

    public func requestedProcessPatterns() -> [String] {
        var all: Set<String> = []
        for manifest in manifests {
            guard permissionStore.isAllowed(pluginId: manifest.id, permission: .processes) else { continue }
            for pat in processPatterns(for: manifest) { all.insert(pat) }
        }
        return Array(all)
    }

    /// Event-driven dispatch: only wakes plugins whose matched process snapshot actually changed.
    @discardableResult
    public func dispatchProcessSnapshot(_ snapshot: [RunningProcessInfo]) -> Bool {
        var anyMutated = false
        for manifest in manifests {
            guard permissionStore.isAllowed(pluginId: manifest.id, permission: .processes),
                  let instance = instances[manifest.id] else { continue }
            let patterns = processPatterns(for: manifest)
            guard !patterns.isEmpty else { continue }
            let matched = ProcessMatcher.match(entries: snapshot, patterns: patterns, excludingPID: -1)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            guard let data = try? encoder.encode(matched),
                  let json = String(data: data, encoding: .utf8) else { continue }
            if lastProcessSignatures[manifest.id] == json { continue }
            lastProcessSignatures[manifest.id] = json
            if instance.dispatchEvent(name: "processes", payloadJSON: json) {
                anyMutated = true
            }
        }
        if anyMutated { renderRevision += 1 }
        return anyMutated
    }

    private func processPatterns(for manifest: PluginManifest) -> [String] {
        let prefs = storageStore.allPreferences(pluginId: manifest.id, specs: manifest.preferences ?? [])
        if case .string(let custom) = prefs["watchedProcesses"] {
            let parsed = custom.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            if !parsed.isEmpty { return parsed }
        }
        return manifest.processMatch ?? []
    }

    @discardableResult
    public func dispatchKey(pluginId: String, key: String) -> Bool {
        guard let instance = instances[pluginId] else { return false }
        let handled = instance.dispatchKey(key)
        if handled { renderRevision += 1 }
        return handled
    }

    @discardableResult
    public func broadcastSystemEvent(
        name: String,
        payloadJSON: String = "{}",
        requiring permission: PluginPermission? = nil
    ) -> Bool {
        var anyMutated = false
        for instance in instances.values {
            if let permission, !permissionStore.isAllowed(pluginId: instance.manifest.id, permission: permission) {
                continue
            }
            if instance.dispatchEvent(name: name, payloadJSON: payloadJSON) {
                anyMutated = true
            }
        }
        if anyMutated { renderRevision += 1 }
        return anyMutated
    }

    public func allMCPTools() -> [(pluginId: String, tool: PluginMCPToolSpec)] {
        manifests.flatMap { manifest in
            (manifest.mcpTools ?? []).map { (manifest.id, $0) }
        }
    }
}
