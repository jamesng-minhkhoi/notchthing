import Foundation
import Observation

@Observable
public final class PluginHostManager {
    public private(set) var manifests: [PluginManifest] = []
    public private(set) var renderRevision: Int = 0
    public private(set) var recentNotifications: [PluginNotificationEvent] = []

    public var collapsedMode: CollapsedSlotMode = .smartPriority
    public var pinnedLeftPluginId: String?
    public var pinnedRightPluginId: String?
    public var carouselIndex: Int = 0

    public let permissionStore: PluginPermissionStore
    private var instances: [String: JSPluginInstance] = [:]

    public init(permissionStore: PluginPermissionStore = PluginPermissionStore()) {
        self.permissionStore = permissionStore
    }

    public func loadPlugin(from directoryURL: URL, autoApprovePermissions: Bool = false) throws -> PluginManifest {
        let manifestURL = directoryURL.appendingPathComponent("manifest.json")
        let manifestData = try Data(contentsOf: manifestURL)
        let manifest = try JSONDecoder().decode(PluginManifest.self, from: manifestData)

        if autoApprovePermissions {
            permissionStore.approve(pluginId: manifest.id, permissions: manifest.permissions)
        }

        let entryURL = directoryURL.appendingPathComponent(manifest.entry)
        let source = try String(contentsOf: entryURL, encoding: .utf8)
        let instance = try JSPluginInstance(
            manifest: manifest,
            source: source,
            permissionStore: permissionStore
        )
        instance.onNotify = { [weak self] event in
            self?.recentNotifications.append(event)
        }

        instances[manifest.id] = instance
        if !manifests.contains(where: { $0.id == manifest.id }) {
            manifests.append(manifest)
        }
        renderRevision += 1
        return manifest
    }

    public func unloadPlugin(id: String) {
        instances.removeValue(forKey: id)
        manifests.removeAll { $0.id == id }
        renderRevision += 1
    }

    public func renderExpanded(pluginId: String) -> NotchNode? {
        instances[pluginId]?.renderExpanded()
    }

    public func dispatchAction(pluginId: String, actionId: String, payloadJSON: String? = nil) {
        instances[pluginId]?.dispatchAction(actionId: actionId, payloadJSON: payloadJSON)
        renderRevision += 1
    }

    public func tickAll() {
        for instance in instances.values {
            instance.dispatchTick()
        }
        renderRevision += 1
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

    public func allMCPTools() -> [(pluginId: String, tool: PluginMCPToolSpec)] {
        manifests.flatMap { manifest in
            (manifest.mcpTools ?? []).map { (manifest.id, $0) }
        }
    }
}
