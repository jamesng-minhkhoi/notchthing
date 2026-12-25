import SwiftUI

struct SettingsPluginsPane: View {
    let pluginRuntime: PluginRuntimeCoordinator
    /// Owned by the window so the stage's wing targeting can drive this pane's heading.
    let pinDrag: PinDragState
    @State private var searchText: String = ""
    @State private var pendingInstall: RegistryEntry?
    @State private var stagedInstall: StagedPluginInstall?
    @State private var showAddSheet = false
    @State private var initialAddInput: String?
    @State private var initialAddSHA256: String?
    @State private var pendingRegistryPrompt: PendingRegistryPrompt?
    @State private var lastConsumedRoute: NotchDeepLinkRoute?
    @State private var statusBanner: String?
    @State private var configuringManifest: PluginManifest?
    @State private var axTrusted = GlobalShortcutManager.isAccessibilityTrusted

    private struct PendingRegistryPrompt: Identifiable {
        let id = UUID()
        let url: URL
        let pluginId: String?
    }

    private var enabledEntries: [RegistryEntry] {
        pluginRuntime.registryEntries.filter { pluginRuntime.isPluginEnabled($0.id) }
    }

    private var availableEntries: [RegistryEntry] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return pluginRuntime.registryEntries.filter { entry in
            !pluginRuntime.isPluginEnabled(entry.id)
                && (q.isEmpty || entry.name.lowercased().contains(q) || entry.description.lowercased().contains(q))
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            SettingsPaneHeading(title: "Plugins") {
                SettingsPinPhrase(targetedSide: pinDrag.targetedSide)
            } accessory: {
                EmptyView()
            }
            .padding(.bottom, 16)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    banners
                    enabledSection
                    if !axTrusted { accessibilityCard }
                    availableSection
                }
                .padding(.bottom, 20)
            }
        }
        .sheet(isPresented: $showAddSheet) {
            SettingsAddPluginSheet(
                pluginRuntime: pluginRuntime,
                initialInput: initialAddInput,
                expectedSHA256: initialAddSHA256,
                onStaged: { staged in
                    showAddSheet = false
                    initialAddInput = nil
                    initialAddSHA256 = nil
                    stagedInstall = staged
                },
                onSubscribed: { message in
                    showAddSheet = false
                    initialAddInput = nil
                    initialAddSHA256 = nil
                    statusBanner = message
                },
                onCancel: {
                    showAddSheet = false
                    initialAddInput = nil
                    initialAddSHA256 = nil
                }
            )
        }
        .sheet(item: $stagedInstall) { staged in
            PluginPermissionConsentSheet(
                entry: staged.entry,
                originLabel: staged.originLabel,
                isSandboxed: staged.isDirectSource,
                sourceCode: staged.sourceCode,
                allowedDomains: allowedDomains(at: staged.stagingDir),
                onCancel: {
                    CommunityPluginImportService.cleanupStaging(staged)
                    stagedInstall = nil
                },
                onEnable: { granted in
                    do {
                        try pluginRuntime.commitStagedInstall(staged, approvedPermissions: granted)
                        } catch {
                        pluginRuntime.installError = error.localizedDescription
                    }
                    stagedInstall = nil
                }
            )
        }
        .sheet(item: $pendingInstall) { entry in
            PluginPermissionConsentSheet(
                entry: entry,
                originLabel: entry.originLabel ?? (entry.official == false ? entry.repo : "Official"),
                isSandboxed: entry.official == false,
                sourceCode: pluginRuntime.scriptSource(for: entry.id),
                allowedDomains: allowedDomains(forPluginId: entry.id),
                onCancel: { pendingInstall = nil },
                onEnable: { granted in
                    Task { await pluginRuntime.installOrUpdate(entry: entry, approvedPermissions: granted) }
                    pendingInstall = nil
                }
            )
        }
        .sheet(item: $configuringManifest) { manifest in
            PluginPreferencesSheet(manifest: manifest, storageStore: pluginRuntime.host.storageStore, permissionStore: pluginRuntime.host.permissionStore) {
                pluginRuntime.notifyPreferencesChanged(pluginId: manifest.id)
            }
        }
        .alert("Add Community Registry?", isPresented: Binding(get: { pendingRegistryPrompt != nil }, set: { if !$0 { pendingRegistryPrompt = nil } }), presenting: pendingRegistryPrompt) { prompt in
            Button("Add Registry") { Task { await subscribeRegistry(feedURL: prompt.url, targetId: prompt.pluginId) } }
            Button("Cancel", role: .cancel) { pendingRegistryPrompt = nil }
        } message: { prompt in
            Text("Allow NotchThing to fetch plugins from \(prompt.url.absoluteString)?")
        }
        .onAppear { consumePendingDeepLink() }
        .onChange(of: pluginRuntime.pendingDeepLink) { _, _ in consumePendingDeepLink() }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("nt.requestPluginInstall"))) { note in
            if pluginRuntime.pendingDeepLink != nil { consumePendingDeepLink(); return }
            guard let id = note.userInfo?["pluginId"] as? String else { return }
            let route = NotchDeepLinkRoute.installId(id)
            if lastConsumedRoute != route { handleDeepLinkRoute(route) }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("nt.requestDirectInstall"))) { note in
            if pluginRuntime.pendingDeepLink != nil { consumePendingDeepLink(); return }
            guard let input = (note.userInfo?["input"] as? String) ?? (note.userInfo?["source"] as? String) else { return }
            let sha = note.userInfo?["sha256"] as? String
            let url = URL(string: input)
            let isZip = url?.scheme?.lowercased() == "https" && url?.path.lowercased().hasSuffix(".zip") == true
            let route: NotchDeepLinkRoute = isZip ? (url.map { .installZip($0, sha256: sha) } ?? .installRepo(input)) : .installRepo(input)
            if lastConsumedRoute != route { handleDeepLinkRoute(route) }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("nt.requestRegistryInstall"))) { note in
            if pluginRuntime.pendingDeepLink != nil { consumePendingDeepLink(); return }
            guard let urlString = (note.userInfo?["registryURL"] as? String) ?? (note.userInfo?["url"] as? String),
                  let feedURL = URL(string: urlString) else { return }
            let targetId = (note.userInfo?["pluginId"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            let route: NotchDeepLinkRoute = targetId != nil ? .installFromRegistry(url: feedURL, pluginId: targetId) : .addRegistry(feedURL)
            if lastConsumedRoute != route { handleDeepLinkRoute(route) }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            axTrusted = GlobalShortcutManager.isAccessibilityTrusted
        }
    }

    @ViewBuilder
    private var banners: some View {
        if statusBanner != nil || pluginRuntime.installError != nil {
            VStack(alignment: .leading, spacing: 4) {
                if let statusBanner {
                    Text(statusBanner).foregroundStyle(SettingsPalette.ink)
                }
                if let err = pluginRuntime.installError {
                    Text(err).foregroundStyle(SettingsPalette.error)
                }
            }
            .font(.system(size: 12))
            .padding(.horizontal, 16)
        }
    }

    private var enabledSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("On")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(SettingsPalette.muted)
                Spacer()
                if Edition.allowsCommunityPlugins {
                    SettingsPrimaryPill(title: "Get plugins") {
                        statusBanner = nil; initialAddInput = nil; initialAddSHA256 = nil; showAddSheet = true
                    }
                }
            }
            .padding(.horizontal, 16)
            enabledCard
        }
    }

    private var enabledCard: some View {
        SettingsGroupBox {
            if enabledEntries.isEmpty {
                Text("No plugins are on yet. Turn one on below.")
                    .font(.system(size: 12))
                    .foregroundStyle(SettingsPalette.muted)
                    .frame(maxWidth: .infinity, minHeight: 48)
            } else {
                ForEach(Array(enabledEntries.enumerated()), id: \.element.id) { idx, entry in
                    row(entry, isLast: idx == enabledEntries.count - 1)
                }
            }
        }
    }

    private var accessibilityCard: some View {
        SettingsGroupBox {
            SettingsRow(
                title: Edition.isAppStore ? "Direct Paste" : "Global shortcuts & Direct Paste",
                subtitle: Edition.isAppStore
                    ? "Allow NotchThing to press ⌘V for you, so Enter pastes into any app"
                    : "Allow Accessibility access so ⌥N and Direct Paste (Enter) work in any app",
                isLast: true
            ) {
                SettingsSecondaryPill(title: "Enable Access") {
                    GlobalShortcutManager.requestAccessibilityPermission()
                }
            }
        }
    }

    private var availableSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Text("Available")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(SettingsPalette.muted)
                Spacer()
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11))
                        .foregroundStyle(SettingsPalette.muted)
                    TextField("Search plugins", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12))
                        .foregroundStyle(SettingsPalette.ink)
                        .focusEffectDisabled()
                }
                .padding(.horizontal, 10)
                .frame(width: 170, height: 24)
                .background(Capsule(style: .continuous).fill(SettingsPalette.segmentTrack))
            }
            .padding(.horizontal, 16)

            SettingsGroupBox {
                if availableEntries.isEmpty {
                    Text(searchText.isEmpty ? "Every plugin is already on." : "No matching plugins.")
                        .font(.system(size: 12))
                        .foregroundStyle(SettingsPalette.muted)
                        .frame(maxWidth: .infinity, minHeight: 48)
                } else {
                    ForEach(Array(availableEntries.enumerated()), id: \.element.id) { idx, entry in
                        row(entry, isLast: idx == availableEntries.count - 1)
                    }
                }
            }
        }
    }

    private func row(_ entry: RegistryEntry, isLast: Bool) -> some View {
        SettingsPluginRow(
            entry: entry,
            pluginRuntime: pluginRuntime,
            isLast: isLast,
            onRequestEnable: { pendingInstall = entry },
            onPreferences: { configuringManifest = $0 },
            onUpdate: { requestUpdate(entry) }
        )
    }

    private func requestUpdate(_ entry: RegistryEntry) {
        let hasNewPermissions = entry.permissions.contains {
            !pluginRuntime.host.permissionStore.isAllowed(pluginId: entry.id, permission: $0)
        }
        if hasNewPermissions {
            pendingInstall = entry
        } else {
            Task { await pluginRuntime.installOrUpdate(entry: entry, approvedPermissions: entry.permissions) }
        }
    }

    private func consumePendingDeepLink() {
        guard let route = pluginRuntime.pendingDeepLink else { return }
        pluginRuntime.pendingDeepLink = nil
        lastConsumedRoute = route
        handleDeepLinkRoute(route)
        Task { @MainActor in lastConsumedRoute = nil }
    }

    private func handleDeepLinkRoute(_ route: NotchDeepLinkRoute) {
        if case .options = route {} else if !Edition.allowsCommunityPlugins { return }
        switch route {
        case .options(let id):
            configuringManifest = pluginRuntime.host.manifests.first { $0.id == id }
        case .installId(let id):
            if let entry = pluginRuntime.registryEntries.first(where: { $0.id == id }) { pendingInstall = entry }
        case .installRepo(let repo):
            statusBanner = nil; initialAddInput = repo; initialAddSHA256 = nil; showAddSheet = true
        case .installZip(let zipURL, let sha256):
            statusBanner = nil; initialAddInput = zipURL.absoluteString; initialAddSHA256 = sha256; showAddSheet = true
        case .installFromRegistry(let regURL, let pluginId):
            pendingRegistryPrompt = PendingRegistryPrompt(url: regURL, pluginId: pluginId)
        case .addRegistry(let regURL):
            pendingRegistryPrompt = PendingRegistryPrompt(url: regURL, pluginId: nil)
        }
    }

    private func subscribeRegistry(feedURL: URL, targetId: String?) async {
        do {
            let count = try await pluginRuntime.subscribeRegistryFeed(feedURL)
            statusBanner = "Added \(count) plugin\(count == 1 ? "" : "s") from \(feedURL.host ?? "registry")"
            if let targetId, let match = pluginRuntime.registryEntries.first(where: { $0.id == targetId }) {
                pendingInstall = match
            }
        } catch {
            pluginRuntime.installError = error.localizedDescription
        }
    }

    private func allowedDomains(at dir: URL) -> [String] {
        guard let data = try? Data(contentsOf: dir.appendingPathComponent("manifest.json")),
              let manifest = try? JSONDecoder().decode(PluginManifest.self, from: data) else { return [] }
        return manifest.allowedDomains ?? []
    }

    private func allowedDomains(forPluginId id: String) -> [String] {
        if let active = pluginRuntime.host.manifests.first(where: { $0.id == id }) {
            return active.allowedDomains ?? []
        }
        return allowedDomains(at: pluginRuntime.pluginsDirectory.appendingPathComponent(id))
    }

    static func iconStyle(for id: String) -> (symbol: String, colors: [Color]) {
        switch id {
        case "com.notchthing.music":
            return ("music.note", [Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255), Color(red: 16 / 255, green: 145 / 255, blue: 62 / 255)])
        case "com.notchthing.focus-timer":
            return ("timer", [Color(red: 1.0, green: 159 / 255, blue: 10 / 255), Color(red: 234 / 255, green: 88 / 255, blue: 12 / 255)])
        case "com.notchthing.agent-monitor":
            return ("sparkles", [Color(red: 191 / 255, green: 90 / 255, blue: 242 / 255), Color(red: 126 / 255, green: 34 / 255, blue: 206 / 255)])
        case "com.notchthing.file-shelf":
            return ("tray.and.arrow.down.fill", [Color(red: 10 / 255, green: 132 / 255, blue: 1.0), Color(red: 37 / 255, green: 99 / 255, blue: 235 / 255)])
        case "com.notchthing.quick-notes":
            return ("note.text", [Color(red: 251 / 255, green: 191 / 255, blue: 36 / 255), Color(red: 217 / 255, green: 119 / 255, blue: 6 / 255)])
        case "com.notchthing.world-clock":
            return ("globe", [Color(red: 56 / 255, green: 189 / 255, blue: 248 / 255), Color(red: 79 / 255, green: 70 / 255, blue: 229 / 255)])
        case "com.notchthing.habit-tracker":
            return ("checkmark.circle.fill", [Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255), Color(red: 16 / 255, green: 145 / 255, blue: 62 / 255)])
        default:
            return ("puzzlepiece.extension.fill", [Color(red: 99 / 255, green: 102 / 255, blue: 241 / 255), Color(red: 67 / 255, green: 56 / 255, blue: 202 / 255)])
        }
    }
}
