import SwiftUI

struct SettingsPluginsPane: View {
    let pluginRuntime: PluginRuntimeCoordinator
    @State private var showStore: Bool = false
    @State private var searchText: String = ""
    @State private var pendingInstall: RegistryEntry?
    @State private var stagedInstall: StagedPluginInstall?
    @State private var showAddSheet = false
    @State private var initialAddInput: String?
    @State private var statusBanner: String?
    @State private var configuringManifest: PluginManifest?
    @State private var hoveredEntry: RegistryEntry?
    @State private var axTrusted = GlobalShortcutManager.isAccessibilityTrusted

    private var displayedEntries: [RegistryEntry] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return pluginRuntime.registryEntries.filter { entry in
            let scopeMatch = showStore || pluginRuntime.isPluginEnabled(entry.id)
            let queryMatch = q.isEmpty
                || entry.name.lowercased().contains(q)
                || entry.description.lowercased().contains(q)
            return scopeMatch && queryMatch
        }
    }

    private var modeHelperText: String {
        switch pluginRuntime.host.collapsedMode {
        case .smartPriority: return "Automatically shows whichever plugin is active right now"
        case .autoCycle: return "Cycles between active plugins every few seconds"
        case .userPinned: return "Always shows the plugins pinned to the left and right sides above"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            SettingsNotchPreviewCard(pluginRuntime: pluginRuntime, hoveredEntry: hoveredEntry)

            SettingsSection(title: "Collapsed Notch") {
                SettingsGroupBox {
                    SettingsRow(
                        title: "When multiple plugins are active",
                        subtitle: modeHelperText,
                        isLast: true
                    ) {
                        SettingsSegmentedControl(
                            selection: Bindable(pluginRuntime.host).collapsedMode,
                            options: [
                                (CollapsedSlotMode.smartPriority, "Automatic"),
                                (CollapsedSlotMode.autoCycle, "Rotate"),
                                (CollapsedSlotMode.userPinned, "Pinned")
                            ]
                        )
                    }
                }
            }

            if !axTrusted {
                SettingsGroupBox {
                    SettingsRow(
                        title: "Global shortcuts & Direct Paste",
                        subtitle: "Allow macOS Accessibility access so ⌥N and Direct Paste (Enter) work in any app",
                        isLast: true
                    ) {
                        SoftPillButton(title: "Enable Access") {
                            GlobalShortcutManager.requestAccessibilityPermission()
                        }
                        .focusEffectDisabled()
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    Text((showStore ? "All Plugins" : "Active Plugins").uppercased())
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(0.55)
                        .foregroundStyle(MagnetiteColor.textMuted)
                        .padding(.leading, 2)
                    Spacer()
                    if showStore {
                        HStack(spacing: 6) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 10.5))
                                .foregroundStyle(MagnetiteColor.textMuted)
                            TextField("Search plugins…", text: $searchText)
                                .textFieldStyle(.plain)
                                .font(.system(size: 11.5))
                                .foregroundStyle(MagnetiteColor.textPrimary)
                                .focusEffectDisabled()
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .frame(width: 150)
                        .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75))
                    }
                    SettingsSegmentedControl(
                        selection: Binding(
                            get: { showStore },
                            set: { next in
                                withAnimation(MagnetiteMotion.snap) {
                                    showStore = next
                                    if !next { searchText = "" }
                                }
                            }
                        ),
                        options: [(false, "Active"), (true, "All Plugins")]
                    )
                    Button {
                        statusBanner = nil
                        initialAddInput = nil
                        showAddSheet = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                                .font(.system(size: 10.5, weight: .bold))
                            Text("Install")
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        .foregroundStyle(.black)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5.5)
                        .background(Color.white, in: Capsule())
                    }
                    .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.96))
                    .focusEffectDisabled()
                }

                if let statusBanner {
                    Text(statusBanner)
                        .font(.system(size: 11.5))
                        .foregroundStyle(MagnetiteColor.success)
                }

                if let err = pluginRuntime.installError {
                    Text(err)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Color(red: 1.0, green: 90 / 255, blue: 95 / 255))
                }

                SettingsGroupBox {
                    if displayedEntries.isEmpty {
                        Text(showStore ? "No matching plugins found." : "Switch to \"All Plugins\" to enable plugins for your notch.")
                            .font(.system(size: 12))
                            .foregroundStyle(MagnetiteColor.textMuted)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 22)
                    } else {
                        ForEach(Array(displayedEntries.enumerated()), id: \.element.id) { idx, entry in
                            pluginRow(entry, isLast: idx == displayedEntries.count - 1)
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            SettingsAddPluginSheet(
                pluginRuntime: pluginRuntime,
                initialInput: initialAddInput,
                onStaged: { staged in
                    showAddSheet = false
                    initialAddInput = nil
                    stagedInstall = staged
                },
                onSubscribed: { message in
                    showAddSheet = false
                    initialAddInput = nil
                    showStore = true
                    statusBanner = message
                },
                onCancel: {
                    showAddSheet = false
                    initialAddInput = nil
                }
            )
        }
        .sheet(item: $stagedInstall) { staged in
            PluginPermissionConsentSheet(
                entry: staged.entry,
                originLabel: staged.originLabel,
                isSandboxed: staged.isDirectSource,
                sourceCode: staged.sourceCode,
                onCancel: { stagedInstall = nil },
                onEnable: { granted in
                    do {
                        try pluginRuntime.commitStagedInstall(staged, approvedPermissions: granted)
                        showStore = true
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
                onCancel: { pendingInstall = nil },
                onEnable: { granted in
                    Task {
                        await pluginRuntime.installOrUpdate(entry: entry, approvedPermissions: granted)
                    }
                    pendingInstall = nil
                }
            )
        }
        .sheet(item: $configuringManifest) { manifest in
            PluginPreferencesSheet(
                manifest: manifest,
                storageStore: pluginRuntime.host.storageStore,
                permissionStore: pluginRuntime.host.permissionStore
            ) {
                pluginRuntime.host.dispatchAction(pluginId: manifest.id, actionId: "preferences_changed")
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("nt.requestPluginInstall"))) { note in
            guard let id = note.userInfo?["pluginId"] as? String else { return }
            if let entry = pluginRuntime.registryEntries.first(where: { $0.id == id }) {
                pendingInstall = entry
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("nt.requestDirectInstall"))) { note in
            guard let source = note.userInfo?["source"] as? String else { return }
            statusBanner = nil
            initialAddInput = source
            showAddSheet = true
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("nt.requestRegistryInstall"))) { note in
            guard let urlString = note.userInfo?["url"] as? String,
                  let feedURL = URL(string: urlString) else { return }
            let targetId = note.userInfo?["pluginId"] as? String
            Task { @MainActor in
                do {
                    let count = try await pluginRuntime.subscribeRegistryFeed(feedURL)
                    showStore = true
                    statusBanner = "Added \(count) plugin\(count == 1 ? "" : "s") from \(feedURL.host ?? "registry")"
                    if let targetId,
                       let match = pluginRuntime.registryEntries.first(where: { $0.id == targetId }) {
                        pendingInstall = match
                    }
                } catch {
                    pluginRuntime.installError = error.localizedDescription
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            axTrusted = GlobalShortcutManager.isAccessibilityTrusted
        }
    }

    private func pluginRow(_ entry: RegistryEntry, isLast: Bool) -> some View {
        let enabled = pluginRuntime.isPluginEnabled(entry.id)
        let installedManifest = pluginRuntime.host.manifests.first(where: { $0.id == entry.id })
        let hasConfig = !(installedManifest?.preferences ?? []).isEmpty
            || !(installedManifest?.commands ?? []).isEmpty
            || !(installedManifest?.permissions ?? []).isEmpty
        let hasUpdate = pluginRuntime.hasUpdate(for: entry)
        let isInstalling = pluginRuntime.installingPluginId == entry.id
        let isHovered = hoveredEntry?.id == entry.id
        let badgeMeta = Self.iconStyle(for: entry.id)

        return VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(LinearGradient(colors: badgeMeta.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(
                        Image(systemName: installedManifest?.icon ?? badgeMeta.symbol)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(.white)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.16), lineWidth: 0.5)
                    )
                    .frame(width: 32, height: 32)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(entry.name)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(MagnetiteColor.textPrimary)
                        if let origin = entry.originLabel, entry.official != true {
                            Text(origin)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(MagnetiteColor.textMuted)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1.5)
                                .background(Color.white.opacity(0.06), in: Capsule())
                        }
                    }
                    Text(entry.description)
                        .font(.system(size: 11.5))
                        .foregroundStyle(MagnetiteColor.textSecondary)
                        .lineLimit(2)
                }

                Spacer(minLength: 8)

                if isInstalling {
                    ProgressView().controlSize(.small)
                } else {
                    HStack(spacing: 10) {
                        if enabled && hasUpdate {
                            PrimaryPillButton(title: "Update") {
                                Task { await pluginRuntime.installOrUpdate(entry: entry, approvedPermissions: entry.permissions) }
                            }
                            .focusEffectDisabled()
                        }
                        if enabled, hasConfig, let manifest = installedManifest {
                            Button {
                                configuringManifest = manifest
                            } label: {
                                Text("Options")
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(Color.white.opacity(0.84))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4.5)
                                    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(Color.white.opacity(0.1), lineWidth: 0.75))
                            }
                            .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.96))
                            .focusEffectDisabled()
                            .opacity(isHovered ? 1 : 0)
                            .blur(radius: isHovered || MagnetiteMotion.reduceMotion ? 0 : 3)
                            .offset(x: isHovered || MagnetiteMotion.reduceMotion ? 0 : 4)
                            .allowsHitTesting(isHovered)
                            .animation(.spring(duration: 0.36, bounce: 0.08), value: isHovered)
                        }
                        Toggle("", isOn: Binding(
                            get: { enabled },
                            set: { next in
                                if next {
                                    pendingInstall = entry
                                } else {
                                    pluginRuntime.setPluginEnabled(entry.id, enabled: false)
                                }
                            }
                        ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .focusEffectDisabled()
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(isHovered ? SettingsPalette.rowHover : Color.clear)
            .contentShape(Rectangle())
            .onHover { hovering in
                withAnimation(.easeOut(duration: 0.14)) {
                    hoveredEntry = hovering ? entry : (hoveredEntry?.id == entry.id ? nil : hoveredEntry)
                }
            }

            if !isLast {
                Rectangle()
                    .fill(SettingsPalette.divider)
                    .frame(height: 0.75)
                    .padding(.leading, 58)
            }
        }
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
