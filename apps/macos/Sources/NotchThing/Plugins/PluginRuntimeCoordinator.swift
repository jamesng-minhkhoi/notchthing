import AppKit
import Foundation
import Observation

@Observable
public final class PluginRuntimeCoordinator {
    public static let musicPluginId = "com.notchthing.music"

    public let host: PluginHostManager
    public let mcpServer: LocalMCPServer
    public var musicEnabled: Bool
    public var activeTabId: String = "__notchthing_overview__"
    public var mcpEnabled: Bool {
        didSet {
            UserDefaults.standard.set(mcpEnabled, forKey: "nt.mcpEnabled")
            if mcpEnabled { try? mcpServer.start() } else { mcpServer.stop() }
        }
    }

    public private(set) var registryEntries: [RegistryEntry] = BuiltInPluginCatalog.fallbackEntries
    public internal(set) var installError: String?
    public private(set) var installingPluginId: String?
    public let pluginsDirectory: URL
    public let devPluginsDirectory: URL
    @ObservationIgnored nonisolated(unsafe) private var devWatcher: PluginDevWatcher?
    private var shortcutManager: GlobalShortcutManager?
    @ObservationIgnored nonisolated(unsafe) private var processMonitorTask: Task<Void, Never>?
    @ObservationIgnored nonisolated(unsafe) private var usageMonitorTask: Task<Void, Never>?
    @ObservationIgnored nonisolated(unsafe) private var clipboardMonitorTask: Task<Void, Never>?
    private var lastPasteboardChangeCount: Int = NSPasteboard.general.changeCount
    private var lastUsageSignature: String = ""
    private let processProvider: any ProcessSnapshotProvider
    private let usageProvider: any AccountUsageProvider
    @ObservationIgnored nonisolated(unsafe) private var tickTimer: Timer?
    private var tickCount: Int = 0
    @ObservationIgnored nonisolated(unsafe) private var sleepWakeObservers: [NSObjectProtocol] = []

    public init(
        processProvider: any ProcessSnapshotProvider = SystemProcessSnapshotProvider(),
        usageProvider: any AccountUsageProvider = LocalCLIUsageScanner()
    ) {
        self.processProvider = processProvider
        self.usageProvider = usageProvider
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let root = appSupport.appendingPathComponent("NotchThing")
        self.pluginsDirectory = root.appendingPathComponent("Plugins")
        self.devPluginsDirectory = root.appendingPathComponent("DevPlugins")

        let permStore = PluginPermissionStore(
            storageURL: root.appendingPathComponent("plugin-permissions.json")
        )
        let storageStore = PluginStorageStore(baseDirectory: root)
        let hostManager = PluginHostManager(
            permissionStore: permStore,
            storageStore: storageStore,
            restorePreferences: true
        )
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
        reloadDevPlugins()
        let watcher = PluginDevWatcher(devPluginsURL: devPluginsDirectory) { [weak self] in
            self?.reloadDevPlugins()
        }
        watcher.start()
        devWatcher = watcher
        let shortcuts = GlobalShortcutManager(
            manifestsProvider: { [weak self] in self?.host.manifests ?? [] },
            onTrigger: { [weak self] pluginId, commandId in
                guard let self else { return }
                self.activeTabId = pluginId
                self.host.dispatchAction(pluginId: pluginId, actionId: "command:\(commandId)")
            }
        )
        shortcuts.start()
        shortcutManager = shortcuts
        if mcpEnabled {
            try? mcpServer.start()
        }
        startTickLoop()
        startProcessMonitorLoop()
        startUsageMonitorLoop()
        startClipboardMonitorLoop()
        observeSystemSleepWake()
        Task { await refreshRegistry() }
    }

    private func observeSystemSleepWake() {
        let nc = NSWorkspace.shared.notificationCenter
        sleepWakeObservers.append(
            nc.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { _ = self?.host.broadcastSystemEvent(name: "system:sleep") }
            }
        )
        sleepWakeObservers.append(
            nc.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { _ = self?.host.broadcastSystemEvent(name: "system:wake") }
            }
        )
    }

    deinit {
        tickTimer?.invalidate()
        processMonitorTask?.cancel()
        usageMonitorTask?.cancel()
        clipboardMonitorTask?.cancel()
        devWatcher?.stop()
        let nc = NSWorkspace.shared.notificationCenter
        for token in sleepWakeObservers { nc.removeObserver(token) }
    }

    private func startProcessMonitorLoop() {
        processMonitorTask?.cancel()
        processMonitorTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                let patterns = self.host.requestedProcessPatterns()
                if !patterns.isEmpty {
                    let snapshot = await self.processProvider.captureSnapshot(matching: patterns)
                    guard !Task.isCancelled else { break }
                    self.host.dispatchProcessSnapshot(snapshot)
                }
                try? await Task.sleep(for: .seconds(3))
            }
        }
    }

    private func startUsageMonitorLoop() {
        usageMonitorTask?.cancel()
        usageMonitorTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                if self.host.manifests.contains(where: { $0.permissions.contains(.processes) }) {
                    await self.refreshUsageNow(force: false)
                }
                try? await Task.sleep(for: .seconds(120))
            }
        }
    }

    private func startClipboardMonitorLoop() {
        clipboardMonitorTask?.cancel()
        lastPasteboardChangeCount = NSPasteboard.general.changeCount
        clipboardMonitorTask = Task { [weak self] in
            let ignoredTypes: Set<String> = [
                "org.nspasteboard.ConcealedType",
                "org.nspasteboard.TransientType",
                "org.nspasteboard.AutoGeneratedType"
            ]
            while !Task.isCancelled {
                guard let self else { break }
                let pb = NSPasteboard.general
                if pb.changeCount != self.lastPasteboardChangeCount {
                    self.lastPasteboardChangeCount = pb.changeCount
                    let types = Set((pb.types ?? []).map(\.rawValue))
                    if types.isDisjoint(with: ignoredTypes) {
                        if let text = pb.string(forType: .string)?.trimmingCharacters(in: .whitespacesAndNewlines),
                           !text.isEmpty,
                           text.count <= 4000,
                           let data = try? JSONEncoder().encode(["kind": "text", "text": text]),
                           let json = String(data: data, encoding: .utf8) {
                            _ = self.host.broadcastSystemEvent(name: "clipboard:change", payloadJSON: json, requiring: .clipboard)
                        } else if self.host.manifests.contains(where: {
                            self.host.permissionStore.isAllowed(pluginId: $0.id, permission: .clipboard)
                        }),
                                  let tiff = NSImage(pasteboard: pb)?.tiffRepresentation {
                            let cacheDir = self.pluginsDirectory.deletingLastPathComponent().appendingPathComponent("ClipboardImages")
                            let imgPath = await Task.detached(priority: .utility) {
                                Self.writePNG(fromTIFF: tiff, to: cacheDir)
                            }.value
                            if let imgPath,
                               let data = try? JSONEncoder().encode(["kind": "image", "path": imgPath, "name": "Screenshot"]),
                               let json = String(data: data, encoding: .utf8) {
                                _ = self.host.broadcastSystemEvent(name: "clipboard:change", payloadJSON: json, requiring: .clipboard)
                            }
                        }
                    }
                }
                try? await Task.sleep(for: .milliseconds(1200))
            }
        }
    }

    private nonisolated static func writePNG(fromTIFF tiff: Data, to cacheDir: URL) -> String? {
        guard let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else {
            return nil
        }
        try? FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
        let url = cacheDir.appendingPathComponent("clip-\(Int(Date().timeIntervalSince1970 * 1000)).png")
        do {
            try png.write(to: url, options: .atomic)
            if let existing = try? FileManager.default.contentsOfDirectory(
                at: cacheDir,
                includingPropertiesForKeys: [.creationDateKey],
                options: [.skipsHiddenFiles]
            ), existing.count > 20 {
                let sorted = existing.sorted { $0.lastPathComponent < $1.lastPathComponent }
                for old in sorted.prefix(existing.count - 20) { try? FileManager.default.removeItem(at: old) }
            }
            return url.path
        } catch {
            return nil
        }
    }

    public func refreshUsageNow(force: Bool = true) async {
        let accounts = await usageProvider.scanLocalAccounts()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(accounts),
              let json = String(data: data, encoding: .utf8) else { return }
        if !force && json == lastUsageSignature { return }
        lastUsageSignature = json
        _ = host.broadcastSystemEvent(name: "usage", payloadJSON: json)
    }

    public func reloadDevPlugins() {
        guard let entries = try? FileManager.default.contentsOfDirectory(
            at: devPluginsDirectory,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return }
        for dir in entries {
            let manifestURL = dir.appendingPathComponent("manifest.json")
            if FileManager.default.fileExists(atPath: manifestURL.path) {
                _ = try? host.loadPlugin(from: dir, autoApprovePermissions: true)
            }
        }
    }

    public func refreshRegistry() async {
        let localEntries = BuiltInPluginCatalog.locallyInstalledEntries(in: pluginsDirectory)
        registryEntries = await BuiltInPluginCatalog.fetchRegistry(extraLocal: localEntries)
    }

    public func subscribeRegistryFeed(_ url: URL) async throws -> Int {
        let fetched = try await BuiltInPluginCatalog.fetchRemoteFeed(at: url)
        BuiltInPluginCatalog.addCustomRegistryURL(url)
        await refreshRegistry()
        return fetched.count
    }

    public func prepareDirectInstall(input: String) async throws -> StagedPluginInstall {
        try await CommunityPluginImportService.prepareDirectInstall(input: input)
    }

    public func prepareLocalInstall(url: URL) throws -> StagedPluginInstall {
        try CommunityPluginImportService.prepareLocalInstall(url: url)
    }

    public func commitStagedInstall(
        _ staged: StagedPluginInstall,
        approvedPermissions: [PluginPermission]
    ) throws {
        _ = try CommunityPluginImportService.commitStagedInstall(staged, into: pluginsDirectory)
        let declined = staged.entry.permissions.filter { !approvedPermissions.contains($0) }
        registryEntries = BuiltInPluginCatalog.mergeRegistry(bundled: registryEntries, remote: [staged.entry])
        setPluginEnabled(
            staged.entry.id,
            enabled: true,
            approvedPermissions: approvedPermissions,
            declinedPermissions: declined
        )
    }

    public func scriptSource(for pluginId: String) -> String? {
        let scriptURL = pluginsDirectory
            .appendingPathComponent(pluginId)
            .appendingPathComponent("plugin.js")
        return try? String(contentsOf: scriptURL, encoding: .utf8)
    }

    public func isPluginEnabled(_ id: String) -> Bool {
        if id == Self.musicPluginId { return musicEnabled }
        return host.manifests.contains(where: { $0.id == id })
    }

    public func hasUpdate(for entry: RegistryEntry) -> Bool {
        guard let installed = host.manifests.first(where: { $0.id == entry.id }) else { return false }
        return PluginInstallerService.isNewerVersion(entry.latestVersion, than: installed.version)
    }

    public func installOrUpdate(entry: RegistryEntry, approvedPermissions: [PluginPermission]) async {
        installError = nil
        let localDir = pluginsDirectory.appendingPathComponent(entry.id)
        let localExists = FileManager.default.fileExists(atPath: localDir.appendingPathComponent("manifest.json").path)
        let needsRemote = (!localExists || hasUpdate(for: entry)) && entry.downloadUrl != nil

        if needsRemote {
            installingPluginId = entry.id
            defer { installingPluginId = nil }
            do {
                _ = try await PluginInstallerService.downloadAndInstall(entry: entry, into: pluginsDirectory)
            } catch {
                installError = error.localizedDescription
                return
            }
        }
        let declined = entry.permissions.filter { !approvedPermissions.contains($0) }
        setPluginEnabled(entry.id, enabled: true, approvedPermissions: approvedPermissions, declinedPermissions: declined)
    }

    public func setPluginEnabled(
        _ id: String,
        enabled: Bool,
        approvedPermissions: [PluginPermission]? = nil,
        declinedPermissions: [PluginPermission] = []
    ) {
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
                host.permissionStore.approve(pluginId: id, permissions: perms, declined: declinedPermissions)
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
        tickCount = 0
        let timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.tickCount &+= 1
                self.host.tickAll()
                if self.host.collapsedMode == .autoCycle,
                   self.host.manifests.count > 1,
                   self.tickCount % 4 == 0 {
                    self.host.carouselIndex += 1
                }
            }
        }
        timer.tolerance = 0.25
        tickTimer = timer
    }
}
