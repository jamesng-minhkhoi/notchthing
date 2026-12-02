import Foundation
import Observation

@Observable
public final class PluginPermissionStore {
    private var grants: [String: Set<PluginPermission>] = [:]
    private let storageURL: URL?

    public init(storageURL: URL? = nil) {
        self.storageURL = storageURL
        load()
    }

    public func approve(pluginId: String, permissions: [PluginPermission]) {
        grants[pluginId] = Set(permissions)
        save()
    }

    public func setPermission(_ permission: PluginPermission, granted: Bool, for pluginId: String) {
        var current = grants[pluginId] ?? []
        if granted {
            current.insert(permission)
        } else {
            current.remove(permission)
        }
        grants[pluginId] = current
        save()
    }

    public func isAllowed(pluginId: String, permission: PluginPermission) -> Bool {
        grants[pluginId]?.contains(permission) ?? false
    }

    public func grantedPermissions(for pluginId: String) -> Set<PluginPermission> {
        grants[pluginId] ?? []
    }

    public func hasConfigured(pluginId: String) -> Bool {
        grants[pluginId] != nil
    }

    public func revokeAll(for pluginId: String) {
        grants.removeValue(forKey: pluginId)
        save()
    }

    private func load() {
        guard let url = storageURL,
              let data = try? Data(contentsOf: url),
              let raw = try? JSONDecoder().decode([String: [PluginPermission]].self, from: data) else {
            return
        }
        grants = raw.mapValues { Set($0) }
    }

    private func save() {
        guard let url = storageURL else { return }
        let raw = grants.mapValues { Array($0) }
        guard let data = try? JSONEncoder().encode(raw) else { return }
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try? data.write(to: url, options: .atomic)
    }
}
