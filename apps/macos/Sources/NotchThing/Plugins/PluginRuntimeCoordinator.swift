import Foundation
import Observation

@Observable
public final class PluginRuntimeCoordinator {
    public static let musicPluginId = "com.notchthing.music"

    public let host: PluginHostManager
    public let mcpServer: LocalMCPServer
    public let fileShelf = FileShelfStore()
    public var musicEnabled: Bool
    public var activeTabId: String = PluginRuntimeCoordinator.musicPluginId
    public var mcpEnabled: Bool {
        didSet {
            UserDefaults.standard.set(mcpEnabled, forKey: "nt.mcpEnabled")
            if mcpEnabled { try? mcpServer.start() } else { mcpServer.stop() }
        }
    }

    public private(set) var registryEntries: [RegistryEntry] = BuiltInPluginCatalog.fallbackEntries
    public let pluginsDirectory: URL
    private var tickTimer: Timer?

    public init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let root = appSupport.appendingPathComponent("NotchThing")
        self.pluginsDirectory = root.appendingPathComponent("Plugins")

        let permStore = PluginPermissionStore(
            storageURL: root.appendingPathComponent("plugin-permissions.json")
        )
        let hostManager = PluginHostManager(permissionStore: permStore, restorePreferences: true)
        self.host = hostManager

        let savedToken = UserDefaults.standard.string(forKey: "nt.mcpBearerToken")
            ?? LocalMCPServer.generateToken()
        UserDefaults.standard.set(savedToken, forKey: "nt.mcpBearerToken")

        self.mcpServer = LocalMCPServer(port: 41920, bearerToken: savedToken, hostManager: hostManager)
        self.mcpEnabled = UserDefaults.standard.object(forKey: "nt.mcpEnabled") as? Bool ?? true
        self.musicEnabled = UserDefaults.standard.object(forKey: "nt.musicEnabled") as? Bool ?? true
    }

    public func start() {
        BuiltInPluginCatalog.ensureBundledPluginsInstalled(in: pluginsDirectory)
        loadEnabledPlugins()
        if mcpEnabled {
            try? mcpServer.start()
        }
        startTickLoop()
        Task { await refreshRegistry() }
    }

    public func refreshRegistry() async {
        registryEntries = await BuiltInPluginCatalog.fetchRegistry()
    }

    public func isPluginEnabled(_ id: String) -> Bool {
        if id == Self.musicPluginId { return musicEnabled }
        return host.manifests.contains(where: { $0.id == id })
    }

    public func setPluginEnabled(_ id: String, enabled: Bool, approvedPermissions: [PluginPermission]? = nil) {
        if id == Self.musicPluginId {
            musicEnabled = enabled
            UserDefaults.standard.set(enabled, forKey: "nt.musicEnabled")
            if !enabled && activeTabId == Self.musicPluginId {
                activeTabId = host.manifests.first?.id ?? ""
            } else if enabled && activeTabId.isEmpty {
                activeTabId = Self.musicPluginId
            }
            return
        }
        if enabled {
            let dir = pluginsDirectory.appendingPathComponent(id)
            if let perms = approvedPermissions {
                host.permissionStore.approve(pluginId: id, permissions: perms)
            }
            _ = try? host.loadPlugin(from: dir, autoApprovePermissions: approvedPermissions == nil)
            if activeTabId.isEmpty { activeTabId = id }
        } else {
            host.unloadPlugin(id: id)
            if activeTabId == id {
                activeTabId = musicEnabled ? Self.musicPluginId : (host.manifests.first?.id ?? "")
            }
        }
        persistEnabledPluginIDs()
    }

    /// Routes non-music dropped files to enabled File Shelf / drop plugins.
    @discardableResult
    public func routeNonMusicFileDrop(url: URL) -> Bool {
        let ext = url.pathExtension.lowercased()
        let imageExts: Set<String> = ["png", "jpg", "jpeg", "webp", "heic", "gif"]
        let kind: DropType = imageExts.contains(ext) ? .image : .file
        guard let targetId = host.routeDrop(
            PluginDropPayload(kind: kind, value: url.path, fileName: url.lastPathComponent)
        ) else {
            return false
        }
        if targetId == "com.notchthing.file-shelf" {
            fileShelf.add(url: url)
        }
        activeTabId = targetId
        return true
    }

    private func loadEnabledPlugins() {
        let defaults = UserDefaults.standard.stringArray(forKey: "nt.enabledPlugins")
            ?? ["com.notchthing.focus-timer", "com.notchthing.agent-monitor", "com.notchthing.file-shelf"]
        for id in defaults where id != Self.musicPluginId {
            let dir = pluginsDirectory.appendingPathComponent(id)
            if FileManager.default.fileExists(atPath: dir.appendingPathComponent("manifest.json").path) {
                _ = try? host.loadPlugin(from: dir, autoApprovePermissions: true)
            }
        }
    }

    private func persistEnabledPluginIDs() {
        let ids = host.manifests.map(\.id)
        UserDefaults.standard.set(ids, forKey: "nt.enabledPlugins")
    }

    private func startTickLoop() {
        tickTimer?.invalidate()
        let timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.host.tickAll()
                if self.host.collapsedMode == .autoCycle, self.host.manifests.count > 1 {
                    self.host.carouselIndex += 1
                }
            }
        }
        timer.tolerance = 0.2
        tickTimer = timer
    }
}
