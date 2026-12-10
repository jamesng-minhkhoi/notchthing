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

    /// Routes non-music dropped files to enabled File Shelf / drop plugins.
    @discardableResult
    public func routeNonMusicFileDrop(url: URL) -> Bool {
        routeNonMusicFileDropPluginName(url: url) != nil
    }

    /// Routes non-music dropped files and returns the matched plugin's display name.
    public func routeNonMusicFileDropPluginName(url: URL) -> String? {
        let ext = url.pathExtension.lowercased()
        let imageExts: Set<String> = ["png", "jpg", "jpeg", "webp", "heic", "gif"]
        let kind: DropType = imageExts.contains(ext) ? .image : .file
        return routeDropPayload(PluginDropPayload(kind: kind, value: url.path, fileName: url.lastPathComponent))
    }

    /// Routes any URL drop (file or web link) to an enabled drop plugin when Music Stash is disabled.
    public func routeDropPluginName(url: URL) -> String? {
        if url.isFileURL {
            return routeNonMusicFileDropPluginName(url: url)
        }
        return routeDropPayload(PluginDropPayload(kind: .url, value: url.absoluteString, fileName: nil))
    }

    /// Routes clipboard paste text/URL to an enabled drop plugin when Music Stash is disabled.
    public func routeClipboardPastePluginName(text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let url = URL(string: trimmed),
           let scheme = url.scheme?.lowercased(),
           scheme == "http" || scheme == "https",
           let pluginName = routeDropPayload(PluginDropPayload(kind: .url, value: trimmed, fileName: nil)) {
            return pluginName
        }
        return routeDropPayload(PluginDropPayload(kind: .text, value: trimmed, fileName: nil))
    }

    private func routeDropPayload(_ payload: PluginDropPayload) -> String? {
        guard let targetId = host.routeDrop(payload) else { return nil }
        activeTabId = targetId
        return host.manifests.first(where: { $0.id == targetId })?.name
    }
}
