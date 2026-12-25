import Foundation

extension PluginRuntimeCoordinator {
    /// Ordered list of currently enabled tab identifiers shown in the HUD navigator.
    public var enabledTabIDs: [String] {
        (musicEnabled ? [Self.musicPluginId] : []) + host.manifests.map(\.id)
    }

    /// Resolves a guaranteed-valid active tab ID for the current layout mode and enabled plugin set.
    public func effectiveTabId(layoutMode: String) -> String {
        let tabs = enabledTabIDs
        guard !tabs.isEmpty else { return "" }
        if tabs.count == 1 { return tabs[0] }
        if layoutMode == "single" {
            return tabs.contains(activeTabId) ? activeTabId : tabs[0]
        }
        if activeTabId == Self.overviewIdentifier {
            return Self.overviewIdentifier
        }
        return tabs.contains(activeTabId) ? activeTabId : Self.overviewIdentifier
    }

    public func reconcileActiveTab(layoutMode: String? = nil) {
        let mode = layoutMode ?? NotchSettingsDefaults.string(
            forKey: NotchSettingsKey.hudLayoutMode,
            fallback: NotchSettingsDefaults.hudLayoutMode
        )
        activeTabId = effectiveTabId(layoutMode: mode)
    }

    /// Plugins the drop target offers: those that take links or files, or else those that take text.
    public var dropPlugins: [PluginManifest] {
        Self.dropPlugins(among: host.manifests.filter { host.faultInfo(pluginId: $0.id) == nil })
    }

    static func dropPlugins(among manifests: [PluginManifest]) -> [PluginManifest] {
        let general = manifests.filter(\.takesLinksOrFiles)
        return general.isEmpty ? manifests.filter { $0.dropTypes?.contains(.text) == true } : general
    }

    /// Text goes to the plugin the drop target names when it takes text, so the two never disagree.
    static func textTarget(among manifests: [PluginManifest]) -> String? {
        let takers = manifests.filter { $0.dropTypes?.contains(.text) == true }
        return (dropPlugins(among: manifests).first { $0.dropTypes?.contains(.text) == true } ?? takers.first)?.id
    }

    /// Hands a dropped or pasted link or file to `pluginId`, or to the first plugin that takes it, and returns its name.
    public func routeDropPluginName(url: URL, to pluginId: String? = nil) -> String? {
        guard url.isFileURL else {
            return routeDropPayload(PluginDropPayload(kind: .url, value: url.absoluteString, fileName: nil), to: pluginId)
        }
        FileGrants.shared.remember(url)
        let imageExts: Set<String> = ["png", "jpg", "jpeg", "webp", "heic", "gif"]
        let kind: DropType = imageExts.contains(url.pathExtension.lowercased()) ? .image : .file
        return routeDropPayload(PluginDropPayload(kind: kind, value: url.path, fileName: url.lastPathComponent), to: pluginId)
    }

    public func routeTextDropPluginName(_ text: String, to pluginId: String? = nil) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let working = host.manifests.filter { host.faultInfo(pluginId: $0.id) == nil }
        return routeDropPayload(PluginDropPayload(kind: .text, value: trimmed, fileName: nil), to: pluginId ?? Self.textTarget(among: working))
    }

    private func routeDropPayload(_ payload: PluginDropPayload, to pluginId: String?) -> String? {
        guard let targetId = host.routeDrop(payload, to: pluginId) else { return nil }
        activeTabId = targetId
        return host.manifests.first(where: { $0.id == targetId })?.name
    }
}

extension PluginManifest {
    var takesLinksOrFiles: Bool { !Set(dropTypes ?? []).isDisjoint(with: [.url, .file]) }
}
