import Foundation

/// Host features a plugin can reach by a reserved action or preference name, whichever plugin it is.
extension PluginRuntimeCoordinator {
    /// A toggle with this key in a plugin's manifest turns the Claude Code limits feed on and off.
    static let liveLimitsKey = "liveLimits"

    func handleHostAction(pluginId: String, actionId: String) {
        switch actionId {
        case "refresh_usage" where host.permissionStore.isAllowed(pluginId: pluginId, permission: .processes):
            Task { await refreshUsageNow(force: true) }
        case "open_options" where host.manifests.contains { $0.id == pluginId && !($0.preferences ?? []).isEmpty }:
            pendingDeepLink = .options(pluginId: pluginId)
            onRequestSettings?()
        default:
            break
        }
    }

    /// Re-installs ⌥N / plugin shortcut monitors, e.g. after Accessibility is granted mid-session.
    public func refreshShortcutMonitors() {
        shortcutManager?.stop()
        shortcutManager?.start()
    }

    func declaresLiveLimits(_ pluginId: String) -> Bool {
        host.manifests.contains { $0.id == pluginId && ($0.preferences ?? []).contains { $0.key == Self.liveLimitsKey } }
    }

    /// Call only after the person changed something: at launch we never touch Claude Code's settings.
    func syncLiveLimits() {
        let wanting = host.manifests.filter { manifest in
            declaresLiveLimits(manifest.id)
                && host.permissionStore.isAllowed(pluginId: manifest.id, permission: .processes)
                && host.storageStore.allPreferences(pluginId: manifest.id, specs: manifest.preferences ?? [])[Self.liveLimitsKey] == .bool(true)
        }
        do {
            if wanting.isEmpty { try limitsFeed.uninstall() } else { try limitsFeed.install() }
            installError = nil
        } catch {
            installError = error.localizedDescription
            for manifest in wanting { host.storageStore.setPreference(pluginId: manifest.id, key: Self.liveLimitsKey, value: .bool(false)) }
        }
        Task { await refreshUsageNow(force: true) }
    }
}
