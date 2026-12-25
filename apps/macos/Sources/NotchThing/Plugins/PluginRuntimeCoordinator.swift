import AppKit
import Foundation
import ImageIO
import Observation

@Observable
public final class PluginRuntimeCoordinator {
    public static let musicPluginId = "com.notchthing.music"
    private static let overviewTabId = "__notchthing_overview__"

    public let host: PluginHostManager
    public let mcpServer: LocalMCPServer
    public var musicEnabled: Bool
    public var activeTabId: String = overviewTabId
    @ObservationIgnored var isHUDExpanded = false
    public var pendingDeepLink: NotchDeepLinkRoute?
    public var onRequestExpandHUD: (() -> Void)?
    public var onRequestSettings: (() -> Void)?
    public var onMusicEnabledChanged: ((Bool) -> Void)?
    public var mcpEnabled: Bool {
        didSet {
            UserDefaults.standard.set(mcpEnabled, forKey: "nt.mcpEnabled")
            if mcpEnabled { try? mcpServer.start() } else { mcpServer.stop() }
        }
    }

    public private(set) var registryEntries: [RegistryEntry] = BuiltInPluginCatalog.fallbackEntries
    public internal(set) var installError: String?
    public private(set) var installingPluginIds: Set<String> = []
    public var installingPluginId: String? { installingPluginIds.first }
    public let pluginsDirectory: URL
    public let devPluginsDirectory: URL
    @ObservationIgnored nonisolated(unsafe) private var devWatcher: PluginDevWatcher?
    @ObservationIgnored nonisolated(unsafe) private var toolFilesObserver: NSObjectProtocol?
    @ObservationIgnored nonisolated(unsafe) var shortcutManager: GlobalShortcutManager?
    @ObservationIgnored nonisolated(unsafe) private var processMonitorTask: Task<Void, Never>?
    @ObservationIgnored nonisolated(unsafe) private var usageMonitorTask: Task<Void, Never>?
    @ObservationIgnored nonisolated(unsafe) private var clipboardMonitorTask: Task<Void, Never>?
    @ObservationIgnored nonisolated(unsafe) var telemetryMonitorTask: Task<Void, Never>?
    private var lastPasteboardChangeCount: Int = NSPasteboard.general.changeCount
    private var lastUsageSignature: String = ""
    private var registryGeneration: Int = 0
    private var isRefreshingUsage: Bool = false
    private let processProvider: any ProcessSnapshotProvider
    private let usageProvider: any AccountUsageProvider
    let telemetryProvider: any TelemetrySnapshotProvider
    let limitsFeed: ClaudeLimitsFeed
    @ObservationIgnored nonisolated(unsafe) private var tickTimer: Timer?
    private var tickCount: Int = 0
    @ObservationIgnored nonisolated(unsafe) private var sleepWakeObservers: [NSObjectProtocol] = []

    public init(
        processProvider: any ProcessSnapshotProvider = SystemProcessSnapshotProvider(),
        usageProvider: any AccountUsageProvider = LocalCLIUsageScanner(),
        telemetryProvider: any TelemetrySnapshotProvider = MacSystemTelemetryProvider(),
        appSupportRootURL: URL? = nil
    ) {
        self.processProvider = processProvider
        self.usageProvider = usageProvider
        self.telemetryProvider = telemetryProvider
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let root = appSupportRootURL ?? appSupport.appendingPathComponent("NotchThing")
        limitsFeed = appSupportRootURL.map { ClaudeLimitsFeed(home: $0, supportRoot: $0) } ?? .standard // Tests stay off ~/.claude.
        self.pluginsDirectory = root.appendingPathComponent("Plugins")
        self.devPluginsDirectory = root.appendingPathComponent("DevPlugins")

        let permStore = PluginPermissionStore(storageURL: root.appendingPathComponent("plugin-permissions.json"))
        permStore.approveMissing(pluginId: Self.musicPluginId, permissions: BuiltInPluginCatalog.musicManifest.permissions)
        let storageStore = PluginStorageStore(baseDirectory: root)
        let hostManager = PluginHostManager(permissionStore: permStore, storageStore: storageStore, restorePreferences: true)
        self.host = hostManager
        let savedToken = UserDefaults.standard.string(forKey: "nt.mcpBearerToken") ?? LocalMCPServer.generateToken()
        UserDefaults.standard.set(savedToken, forKey: "nt.mcpBearerToken")

        self.mcpServer = LocalMCPServer(port: LocalMCPServer.configuredPort, bearerToken: savedToken, hostManager: hostManager)
        self.mcpEnabled = UserDefaults.standard.object(forKey: "nt.mcpEnabled") as? Bool ?? true
        self.musicEnabled = UserDefaults.standard.object(forKey: "nt.musicEnabled") as? Bool ?? true

        hostManager.onActionDispatched = { [weak self] pluginId, actionId in
            self?.handleHostAction(pluginId: pluginId, actionId: actionId)
        }
    }

    public func start() {
        FileGrants.shared.restore()
        BuiltInPluginCatalog.ensureBundledPluginsInstalled(in: pluginsDirectory)
        loadEnabledPlugins()
        reloadDevPlugins()
        reconcileActiveTab()
        let watcher = PluginDevWatcher(devPluginsURL: devPluginsDirectory) { [weak self] in self?.reloadDevPlugins() }
        watcher.start()
        devWatcher = watcher
        let shortcuts = GlobalShortcutManager(
            manifestsProvider: { [weak self] in self?.host.manifests ?? [] },
            onTrigger: { [weak self] pluginId, commandId in
                guard let self else { return }
                self.activeTabId = pluginId
                self.host.dispatchAction(pluginId: pluginId, actionId: "command:\(commandId)")
                self.onRequestExpandHUD?()
            }
        )
        shortcuts.start()
        shortcutManager = shortcuts
        if mcpEnabled { try? mcpServer.start() }
        resumeBackgroundLoops()
        observeSystemSleepWake()
        toolFilesObserver = NotificationCenter.default.addObserver(forName: .toolFilesShared, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in await self?.refreshUsageNow(force: true) }
        }
        Task { await refreshRegistry() }
    }

    private func resumeBackgroundLoops() {
        startTickLoop()
        startProcessMonitorLoop()
        startUsageMonitorLoop()
        startClipboardMonitorLoop()
        startTelemetryMonitorLoop()
    }

    private func pauseBackgroundLoops() {
        tickTimer?.invalidate()
        tickTimer = nil
        processMonitorTask?.cancel()
        processMonitorTask = nil
        usageMonitorTask?.cancel()
        usageMonitorTask = nil
        clipboardMonitorTask?.cancel()
        clipboardMonitorTask = nil
        telemetryMonitorTask?.cancel()
        telemetryMonitorTask = nil
    }

    private func observeSystemSleepWake() {
        let nc = NSWorkspace.shared.notificationCenter
        let onSleep = nc.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                _ = self.host.broadcastSystemEvent(name: "system:sleep")
                self.pauseBackgroundLoops()
            }
        }
        let onWake = nc.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.resumeBackgroundLoops()
                _ = self.host.broadcastSystemEvent(name: "system:wake")
            }
        }
        sleepWakeObservers.append(contentsOf: [onSleep, onWake])
    }

    deinit {
        tickTimer?.invalidate()
        processMonitorTask?.cancel()
        usageMonitorTask?.cancel()
        clipboardMonitorTask?.cancel()
        telemetryMonitorTask?.cancel()
        devWatcher?.stop()
        shortcutManager?.stop()
        if let toolFilesObserver { NotificationCenter.default.removeObserver(toolFilesObserver) }
        let server = mcpServer
        Task { @MainActor in server.stop() }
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

    func hasAllowedPlugin(_ permission: PluginPermission) -> Bool {
        host.manifests.contains { host.permissionStore.isAllowed(pluginId: $0.id, permission: permission) }
    }

    private func startUsageMonitorLoop() {
        usageMonitorTask?.cancel()
        usageMonitorTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                if self.hasAllowedPlugin(.processes) {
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
            let ignoredTypes: Set<String> = ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType", "org.nspasteboard.AutoGeneratedType"]
            while !Task.isCancelled {
                guard let self else { break }
                if self.hasAllowedPlugin(.clipboard) {
                    await self.pollClipboardOnce(ignoredTypes: ignoredTypes)
                }
                try? await Task.sleep(for: .milliseconds(1200))
            }
        }
    }

    private func pollClipboardOnce(ignoredTypes: Set<String>) async {
        let pb = NSPasteboard.general
        guard pb.changeCount != lastPasteboardChangeCount else { return }
        lastPasteboardChangeCount = pb.changeCount
        let types = Set((pb.types ?? []).map(\.rawValue))
        guard types.isDisjoint(with: ignoredTypes) else { return }
        if let text = pb.string(forType: .string)?.trimmingCharacters(in: .whitespacesAndNewlines),
           !text.isEmpty, text.count <= 4000,
           let data = try? JSONEncoder().encode(["kind": "text", "text": text]),
           let json = String(data: data, encoding: .utf8) {
            _ = host.broadcastSystemEvent(name: "clipboard:change", payloadJSON: json, requiring: .clipboard)
        } else if let rawData = pb.data(forType: .png) ?? pb.data(forType: .tiff) {
            let cacheDir = pluginsDirectory.deletingLastPathComponent().appendingPathComponent("ClipboardImages")
            let imgPath = await Task.detached(priority: .utility) { Self.writePNG(fromRawImageData: rawData, to: cacheDir) }.value
            if let imgPath,
               let data = try? JSONEncoder().encode(["kind": "image", "path": imgPath, "name": "Screenshot"]),
               let json = String(data: data, encoding: .utf8) {
                _ = host.broadcastSystemEvent(name: "clipboard:change", payloadJSON: json, requiring: .clipboard)
            }
        }
    }

    private nonisolated static func writePNG(fromRawImageData rawData: Data, to cacheDir: URL) -> String? {
        let thumbOpts = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1600
        ] as CFDictionary
        let pngData: Data? = if let src = CGImageSourceCreateWithData(rawData as CFData, nil),
                                let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, thumbOpts) {
            NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])
        } else {
            NSBitmapImageRep(data: rawData)?.representation(using: .png, properties: [:])
        }
        guard let png = pngData else { return nil }
        try? FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
        let url = cacheDir.appendingPathComponent("clip-\(Int(Date().timeIntervalSince1970 * 1000)).png")
        guard (try? png.write(to: url, options: .atomic)) != nil else { return nil }
        if let existing = try? FileManager.default.contentsOfDirectory(
            at: cacheDir, includingPropertiesForKeys: [.creationDateKey], options: [.skipsHiddenFiles]
        ), existing.count > 20 {
            for old in existing.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }).prefix(existing.count - 20) {
                try? FileManager.default.removeItem(at: old)
            }
        }
        return url.path
    }

    public func refreshUsageNow(force: Bool = true) async {
        guard !isRefreshingUsage, hasAllowedPlugin(.processes) else { return }
        isRefreshingUsage = true
        defer { isRefreshingUsage = false }
        let accounts = await usageProvider.scanLocalAccounts()
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(accounts), let json = String(data: data, encoding: .utf8) else { return }
        if !force && json == lastUsageSignature { return }
        lastUsageSignature = json
        _ = host.broadcastSystemEvent(name: "usage", payloadJSON: json, requiring: .processes)
    }

    public func reloadDevPlugins() {
        guard let entries = try? FileManager.default.contentsOfDirectory(at: devPluginsDirectory, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]) else { return }
        for dir in entries {
            let manifestURL = dir.appendingPathComponent("manifest.json")
            if FileManager.default.fileExists(atPath: manifestURL.path) {
                _ = try? host.loadPlugin(from: dir, autoApprovePermissions: true)
            }
        }
        if hasAllowedPlugin(.telemetry) {
            Task { await self.refreshTelemetryNow() }
        }
    }

    public func refreshRegistry() async {
        registryGeneration &+= 1
        let gen = registryGeneration
        let fetched = await BuiltInPluginCatalog.fetchRegistry()
        guard gen == registryGeneration else { return }
        let localEntries = BuiltInPluginCatalog.locallyInstalledEntries(in: pluginsDirectory)
        registryEntries = BuiltInPluginCatalog.mergeRegistry(bundled: fetched, remote: localEntries, allowOfficialOverrides: false)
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

    public func commitStagedInstall(_ staged: StagedPluginInstall, approvedPermissions: [PluginPermission]) throws {
        _ = try CommunityPluginImportService.commitStagedInstall(staged, into: pluginsDirectory)
        let declined = staged.entry.permissions.filter { !approvedPermissions.contains($0) }
        registryEntries = BuiltInPluginCatalog.mergeRegistry(bundled: registryEntries, remote: [staged.entry])
        setPluginEnabled(staged.entry.id, enabled: true, approvedPermissions: approvedPermissions, declinedPermissions: declined)
    }

    public func scriptSource(for pluginId: String) -> String? {
        let scriptURL = pluginsDirectory.appendingPathComponent(pluginId).appendingPathComponent("plugin.js")
        return try? String(contentsOf: scriptURL, encoding: .utf8)
    }

    public func isPluginEnabled(_ id: String) -> Bool {
        if id == Self.musicPluginId { return musicEnabled }
        return host.manifests.contains(where: { $0.id == id })
    }

    public func manifestForOptions(entry: RegistryEntry) -> PluginManifest? {
        host.manifests.first(where: { $0.id == entry.id })
            ?? (entry.id == Self.musicPluginId ? BuiltInPluginCatalog.musicManifest : nil)
    }

    public var musicEqualizerStyle: String {
        _ = host.renderRevision
        return BuiltInPluginCatalog.resolveEqualizerStyle(storageStore: host.storageStore)
    }

    public func notifyPreferencesChanged(pluginId: String) {
        if declaresLiveLimits(pluginId) { syncLiveLimits() }
        host.dispatchAction(pluginId: pluginId, actionId: "preferences_changed")
        host.bumpRenderRevision()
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
            guard !installingPluginIds.contains(entry.id) else { return }
            installingPluginIds.insert(entry.id)
            defer { installingPluginIds.remove(entry.id) }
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
            reconcileActiveTab()
            host.bumpRenderRevision()
            onMusicEnabledChanged?(enabled)
            return
        }
        if enabled {
            let dir = pluginsDirectory.appendingPathComponent(id)
            if let perms = approvedPermissions {
                host.permissionStore.approve(pluginId: id, permissions: perms, declined: declinedPermissions)
            }
            let shouldAutoApprove = (approvedPermissions == nil) && BuiltInPluginCatalog.isBundledOfficial(id: id)
            do {
                _ = try host.loadPlugin(from: dir, autoApprovePermissions: shouldAutoApprove)
                installError = nil
                if declaresLiveLimits(id) { syncLiveLimits() }
                if activeTabId.isEmpty { activeTabId = id }
                if host.permissionStore.isAllowed(pluginId: id, permission: .telemetry) {
                    Task { await self.refreshTelemetryNow() }
                }
            } catch {
                installError = error.localizedDescription
            }
        } else {
            let hadLiveLimits = declaresLiveLimits(id)
            host.unloadPlugin(id: id)
            if hadLiveLimits { syncLiveLimits() }
        }
        reconcileActiveTab()
        persistEnabledPluginIDs()
        refreshShortcutMonitors() // Its own shortcuts came or went.
    }

    static var overviewIdentifier: String { Self.overviewTabId }

    private func loadEnabledPlugins() {
        let defaults = UserDefaults.standard.stringArray(forKey: "nt.enabledPlugins")
            ?? ["com.notchthing.focus-timer", "com.notchthing.agent-monitor", "com.notchthing.file-shelf"]
        for id in defaults where id != Self.musicPluginId {
            let dir = pluginsDirectory.appendingPathComponent(id)
            if FileManager.default.fileExists(atPath: dir.appendingPathComponent("manifest.json").path) {
                _ = try? host.loadPlugin(from: dir, autoApprovePermissions: BuiltInPluginCatalog.isBundledOfficial(id: id))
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
                   self.host.activePluginsCount > 1,
                   self.tickCount % 4 == 0 {
                    self.host.carouselIndex += 1
                }
            }
        }
        timer.tolerance = 0.25
        tickTimer = timer
    }
}
