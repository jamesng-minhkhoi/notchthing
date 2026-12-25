import Foundation
import Observation

public enum PluginHostError: Error, LocalizedError {
    case incompatibleHostVersion(required: String, current: String)
    case invalidPluginId(String)
    case unsafeEntryPath(String)

    public var errorDescription: String? {
        switch self {
        case let .incompatibleHostVersion(required, current):
            return "Plugin requires NotchThing \(required) or newer (current: \(current))."
        case let .invalidPluginId(id):
            return "Invalid plugin identifier '\(id)'."
        case let .unsafeEntryPath(entry):
            return "Plugin entry path '\(entry)' escapes the plugin directory."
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
    public var onActionDispatched: ((String, String) -> Void)?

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
    private var pluginDirectories: [String: URL] = [:]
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
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.6.0"
    }()

    public func loadPlugin(from directoryURL: URL, autoApprovePermissions: Bool = false) throws -> PluginManifest {
        let manifestURL = directoryURL.appendingPathComponent("manifest.json")
        let manifestData = try Data(contentsOf: manifestURL)
        let manifest = try JSONDecoder().decode(PluginManifest.self, from: manifestData)

        let trimmedId = manifest.id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedId.isEmpty,
              trimmedId == manifest.id,
              trimmedId != ".",
              !manifest.id.contains(".."),
              !manifest.id.contains("/"),
              !manifest.id.contains("\\") else {
            throw PluginHostError.invalidPluginId(manifest.id)
        }

        if PluginInstallerService.isNewerVersion(manifest.minHostVersion, than: Self.currentHostVersion) {
            throw PluginHostError.incompatibleHostVersion(required: manifest.minHostVersion, current: Self.currentHostVersion)
        }

        let baseDir = directoryURL.standardizedFileURL
        let entryURL = baseDir.appendingPathComponent(manifest.entry).standardizedFileURL
        let basePrefix = baseDir.path.hasSuffix("/") ? baseDir.path : baseDir.path + "/"
        guard entryURL.path.hasPrefix(basePrefix) else {
            throw PluginHostError.unsafeEntryPath(manifest.entry)
        }
        let entryResourceValues = try? entryURL.resourceValues(forKeys: [.isSymbolicLinkKey])
        let entryAttrs = try? FileManager.default.attributesOfItem(atPath: entryURL.path)
        if entryResourceValues?.isSymbolicLink == true
            || (entryAttrs?[.type] as? FileAttributeType) == .typeSymbolicLink {
            throw PluginHostError.unsafeEntryPath(manifest.entry)
        }
        let resolvedBase = baseDir.resolvingSymlinksInPath().path
        let resolvedPrefix = resolvedBase.hasSuffix("/") ? resolvedBase : resolvedBase + "/"
        guard entryURL.resolvingSymlinksInPath().path.hasPrefix(resolvedPrefix) else {
            throw PluginHostError.unsafeEntryPath(manifest.entry)
        }

        if autoApprovePermissions {
            permissionStore.approveMissing(pluginId: manifest.id, permissions: manifest.permissions)
        }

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
        pluginDirectories[manifest.id] = directoryURL
        if let existingIndex = manifests.firstIndex(where: { $0.id == manifest.id }) {
            manifests[existingIndex] = manifest
        } else {
            manifests.append(manifest)
        }
        renderRevision += 1
        return manifest
    }

    /// A tripped breaker, or the error thrown by the surface being shown.
    public func faultInfo(pluginId: String, card: Bool = false) -> String? {
        guard let instance = instances[pluginId] else { return nil }
        if instance.isFaulted { return instance.lastError ?? "Plugin paused after repeated errors." }
        return card ? instance.cardError : instance.expandedError
    }

    public func resetFault(pluginId: String) {
        if let dir = pluginDirectories[pluginId],
           (try? loadPlugin(from: dir, autoApprovePermissions: false)) != nil {
            return
        }
        instances[pluginId]?.resetFault()
        renderRevision += 1
    }

    public func unloadPlugin(id: String) {
        instances[id]?.teardown()
        instances.removeValue(forKey: id)
        lastProcessSignatures.removeValue(forKey: id)
        pluginDirectories.removeValue(forKey: id)
        manifests.removeAll { $0.id == id }
        if pinnedLeftPluginId == id { pinnedLeftPluginId = nil }
        if pinnedRightPluginId == id { pinnedRightPluginId = nil }
        renderRevision += 1
    }

    public func renderExpanded(pluginId: String) -> NotchNode? {
        instances[pluginId]?.renderExpanded()
    }

    public func renderCard(pluginId: String) -> NotchNode? {
        instances[pluginId]?.renderCard()
    }

    public func dispatchAction(pluginId: String, actionId: String, payloadJSON: String? = nil) {
        guard let instance = instances[pluginId], !instance.isFaulted else { return }
        instance.dispatchAction(actionId: actionId, payloadJSON: payloadJSON)
        renderRevision += 1
        onActionDispatched?(pluginId, actionId)
    }

    public func bumpRenderRevision() { renderRevision += 1 }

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

    /// Routes a dropped payload to `pluginId`, or to the first enabled plugin claiming that DropType.
    @discardableResult
    public func routeDrop(_ payload: PluginDropPayload, to pluginId: String? = nil) -> String? {
        guard let target = manifests.first(where: {
            (pluginId == nil || $0.id == pluginId) && ($0.dropTypes ?? []).contains(payload.kind)
                && instances[$0.id]?.isFaulted == false
        }),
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
                permissionStore.isAllowed(pluginId: manifest.id, permission: .mcp)
                    && (manifest.mcpTools?.contains(where: { $0.name == toolName }) ?? false)
            }?.id ?? manifests.first { manifest in
                manifest.mcpTools?.contains(where: { $0.name == toolName }) ?? false
            }?.id
        }
        guard let id = targetId,
              let instance = instances[id],
              instance.manifest.mcpTools?.contains(where: { $0.name == toolName }) == true else {
            return #"{"ok":false,"error":"No enabled plugin handles tool."}"#
        }
        let wasFaulted = instance.isFaulted
        let result = instance.dispatchMCP(toolName: toolName, argsJSON: argsJSON)
        if !wasFaulted && permissionStore.isAllowed(pluginId: id, permission: .mcp) {
            renderRevision += 1
        }
        return result
    }

    public var activePluginsCount: Int {
        manifests.reduce(0) { count, manifest in
            instances[manifest.id]?.renderCollapsed() != nil ? count + 1 : count
        }
    }

    /// Resolves collapsed notch left/right ear nodes with manifest gating, per-side pin isolation, and deterministic tie-breaking.
    public func resolveCollapsedSlots() -> CollapsedRender? {
        let active: [(id: String, manifest: PluginManifest, render: CollapsedRender)] = manifests.compactMap { m in
            guard let r = instances[m.id]?.renderCollapsed() else { return nil }
            return (m.id, m, r)
        }
        guard !active.isEmpty else { return nil }

        let supportsLeft: ((id: String, manifest: PluginManifest, render: CollapsedRender)) -> Bool = {
            ($0.manifest.collapsed?.supportsLeftSlot ?? true) && $0.render.left != nil
        }
        let supportsRight: ((id: String, manifest: PluginManifest, render: CollapsedRender)) -> Bool = {
            ($0.manifest.collapsed?.supportsRightSlot ?? true) && $0.render.right != nil
        }
        let byPriorityDesc: ((id: String, manifest: PluginManifest, render: CollapsedRender), (id: String, manifest: PluginManifest, render: CollapsedRender)) -> Bool = { lhs, rhs in
            let lp = lhs.render.priority ?? lhs.manifest.collapsed?.defaultPriority ?? 0
            let rp = rhs.render.priority ?? rhs.manifest.collapsed?.defaultPriority ?? 0
            if lp != rp { return lp > rp }
            return lhs.id < rhs.id
        }

        let sorted = active.sorted(by: byPriorityDesc)
        let cycled = collapsedMode == .autoCycle ? active[abs(carouselIndex) % active.count] : nil

        let leftNode: NotchNode?
        if let pinnedLeft = pinnedLeftPluginId, !pinnedLeft.isEmpty {
            leftNode = active.first(where: { $0.id == pinnedLeft && supportsLeft($0) })?.render.left
        } else if let cycled, supportsLeft(cycled) {
            leftNode = cycled.render.left
        } else {
            leftNode = sorted.first(where: supportsLeft)?.render.left
        }

        let rightNode: NotchNode?
        if let pinnedRight = pinnedRightPluginId, !pinnedRight.isEmpty {
            rightNode = active.first(where: { $0.id == pinnedRight && supportsRight($0) })?.render.right
        } else if let cycled, supportsRight(cycled) {
            rightNode = cycled.render.right
        } else {
            rightNode = sorted.first(where: supportsRight)?.render.right
        }

        guard leftNode != nil || rightNode != nil else { return nil }
        let priority = sorted.first?.render.priority ?? sorted.first?.manifest.collapsed?.defaultPriority
        let accentOwner = active.first { leftNode != nil && $0.render.left == leftNode }
            ?? active.first { rightNode != nil && $0.render.right == rightNode }
        return CollapsedRender(left: leftNode, right: rightNode, priority: priority, accentColor: accentOwner?.render.accentColor)
    }

    /// What a plugin is in the middle of right now, such as a running timer. It outranks the music bars and any pin.
    public func liveRender() -> CollapsedRender? {
        manifests.compactMap { instances[$0.id]?.renderCollapsed() }
            .filter { $0.live == true }
            .enumerated()
            .max { ($0.element.priority ?? 0, -$0.offset) < ($1.element.priority ?? 0, -$1.offset) }?.element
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

    private struct ProcessSignatureEntry: Encodable {
        let pid: Int32
        let name: String
        let command: String
        let cpuRounded: Int
        let cwd: String?
    }

    /// Event-driven dispatch: only wakes plugins whose matched process snapshot actually changed.
    @discardableResult
    public func dispatchProcessSnapshot(_ snapshot: [RunningProcessInfo]) -> Bool {
        var anyMutated = false
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        for manifest in manifests {
            guard permissionStore.isAllowed(pluginId: manifest.id, permission: .processes),
                  let instance = instances[manifest.id] else { continue }
            let patterns = processPatterns(for: manifest)
            guard !patterns.isEmpty else { continue }
            let matched = ProcessMatcher.match(entries: snapshot, patterns: patterns, excludingPID: -1)
            let sigEntries = matched.map {
                ProcessSignatureEntry(pid: $0.pid, name: $0.name, command: $0.command, cpuRounded: Int($0.cpu.rounded()), cwd: $0.cwd)
            }
            guard let sigData = try? encoder.encode(sigEntries),
                  let sig = String(data: sigData, encoding: .utf8) else { continue }
            if lastProcessSignatures[manifest.id] == sig { continue }
            lastProcessSignatures[manifest.id] = sig
            guard let payloadData = try? encoder.encode(matched),
                  let json = String(data: payloadData, encoding: .utf8) else { continue }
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
            guard permissionStore.isAllowed(pluginId: manifest.id, permission: .mcp) else {
                return [(pluginId: String, tool: PluginMCPToolSpec)]()
            }
            return (manifest.mcpTools ?? []).map { (manifest.id, $0) }
        }
    }
}
