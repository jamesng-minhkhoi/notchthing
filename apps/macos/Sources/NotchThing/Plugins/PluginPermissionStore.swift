import Foundation
import Observation

@Observable
public final class PluginPermissionStore {
    private struct PersistedStore: Codable {
        let grants: [String: [PluginPermission]]
        let revoked: [String: [PluginPermission]]
    }

    private var grants: [String: Set<PluginPermission>] = [:]
    private var revoked: [String: Set<PluginPermission>] = [:]
    private let storageURL: URL?

    public init(storageURL: URL? = nil) {
        self.storageURL = storageURL
        load()
    }

    public func approve(pluginId: String, permissions: [PluginPermission], declined: [PluginPermission] = []) {
        grants[pluginId] = Set(permissions)
        var denied = revoked[pluginId] ?? []
        denied.subtract(permissions)
        denied.formUnion(declined)
        revoked[pluginId] = denied.isEmpty ? nil : denied
        save()
    }

    /// Grants any manifest permissions not explicitly revoked by the user.
    /// Ensures built-in plugin upgrades (e.g. Quick Notes adding `notes`) work without overwriting user revocations.
    public func approveMissing(pluginId: String, permissions: [PluginPermission]) {
        var current = grants[pluginId] ?? []
        let denied = revoked[pluginId] ?? []
        var changed = grants[pluginId] == nil
        for perm in permissions where !denied.contains(perm) && !current.contains(perm) {
            current.insert(perm)
            changed = true
        }
        if changed {
            grants[pluginId] = current
            save()
        }
    }

    public func setPermission(_ permission: PluginPermission, granted: Bool, for pluginId: String) {
        var current = grants[pluginId] ?? []
        var denied = revoked[pluginId] ?? []
        if granted {
            current.insert(permission)
            denied.remove(permission)
        } else {
            current.remove(permission)
            denied.insert(permission)
        }
        grants[pluginId] = current
        revoked[pluginId] = denied.isEmpty ? nil : denied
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
        revoked.removeValue(forKey: pluginId)
        save()
    }

    private func load() {
        guard let url = storageURL,
              let data = try? Data(contentsOf: url) else {
            return
        }
        if let decoded = try? JSONDecoder().decode(PersistedStore.self, from: data) {
            grants = decoded.grants.mapValues { Set($0) }
            revoked = decoded.revoked.mapValues { Set($0) }
            return
        }
        if let legacy = try? JSONDecoder().decode([String: [PluginPermission]].self, from: data) {
            grants = legacy.mapValues { Set($0) }
            revoked = [:]
        }
    }

    private func save() {
        guard let url = storageURL else { return }
        let payload = PersistedStore(
            grants: grants.mapValues { Array($0) },
            revoked: revoked.mapValues { Array($0) }
        )
        guard let data = try? JSONEncoder().encode(payload) else { return }
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try? data.write(to: url, options: .atomic)
    }
}
