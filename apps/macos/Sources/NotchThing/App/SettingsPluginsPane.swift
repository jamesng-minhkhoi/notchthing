import SwiftUI

struct SettingsPluginsPane: View {
    let pluginRuntime: PluginRuntimeCoordinator
    @State private var filter: String = "all"
    @State private var searchText: String = ""
    @State private var pendingInstall: RegistryEntry?
    @State private var configuringManifest: PluginManifest?

    private var filteredEntries: [RegistryEntry] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return pluginRuntime.registryEntries.filter { entry in
            let installedMatch = filter == "all" || pluginRuntime.isPluginEnabled(entry.id)
            let queryMatch = q.isEmpty
                || entry.name.lowercased().contains(q)
                || entry.description.lowercased().contains(q)
            return installedMatch && queryMatch
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            SettingsSection(title: "Collapsed Notch Multi-Plugin Slots") {
                SettingsGroupBox {
                    SettingsRow(
                        title: "Slot behavior",
                        subtitle: "Controls what appears beside the camera when multiple plugins run",
                        isLast: pluginRuntime.host.collapsedMode != .userPinned
                    ) {
                        Picker("", selection: Bindable(pluginRuntime.host).collapsedMode) {
                            Text("Smart Priority").tag(CollapsedSlotMode.smartPriority)
                            Text("User-Pinned").tag(CollapsedSlotMode.userPinned)
                            Text("Auto-Cycle").tag(CollapsedSlotMode.autoCycle)
                        }
                        .labelsHidden()
                        .frame(width: 150)
                        .focusEffectDisabled()
                    }

                    if pluginRuntime.host.collapsedMode == .userPinned {
                        SettingsRow(title: "Left ear plugin") {
                            Picker("", selection: Binding(
                                get: { pluginRuntime.host.pinnedLeftPluginId ?? "" },
                                set: { pluginRuntime.host.pinnedLeftPluginId = $0.isEmpty ? nil : $0 }
                            )) {
                                Text("Auto").tag("")
                                ForEach(pluginRuntime.host.manifests) { m in
                                    Text(m.name).tag(m.id)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 150)
                            .focusEffectDisabled()
                        }
                        SettingsRow(title: "Right ear plugin", isLast: true) {
                            Picker("", selection: Binding(
                                get: { pluginRuntime.host.pinnedRightPluginId ?? "" },
                                set: { pluginRuntime.host.pinnedRightPluginId = $0.isEmpty ? nil : $0 }
                            )) {
                                Text("Auto").tag("")
                                ForEach(pluginRuntime.host.manifests) { m in
                                    Text(m.name).tag(m.id)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 150)
                            .focusEffectDisabled()
                        }
                    }
                }
            }

            if !GlobalShortcutManager.isAccessibilityTrusted {
                SettingsGroupBox {
                    SettingsRow(
                        title: "Global plugin shortcuts",
                        subtitle: "Grant Accessibility permission so plugin hotkeys work in any app",
                        isLast: true
                    ) {
                        SoftPillButton(title: "Enable Shortcuts") {
                            GlobalShortcutManager.requestAccessibilityPermission()
                        }
                        .focusEffectDisabled()
                    }
                }
            }

            SettingsSection(
                title: "Open Plugin Registry",
                footnote: "Synced from github.com/jamesng-minhkhoi/notchthing-registry"
            ) {
                HStack(spacing: 10) {
                    Picker("", selection: $filter) {
                        Text("Browse Registry").tag("all")
                        Text("Installed").tag("installed")
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 210)
                    .focusEffectDisabled()

                    Spacer()

                    TextField("Search plugins…", text: $searchText)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 190)
                        .focusEffectDisabled()
                }
                .padding(.bottom, 6)

                if let err = pluginRuntime.installError {
                    Text(err)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Color(red: 1.0, green: 90 / 255, blue: 95 / 255))
                        .padding(.bottom, 4)
                }

                VStack(spacing: 8) {
                    ForEach(filteredEntries) { entry in
                        pluginRow(entry)
                    }
                }
            }
        }
        .sheet(item: $pendingInstall) { entry in
            permissionApprovalSheet(entry)
        }
        .sheet(item: $configuringManifest) { manifest in
            PluginPreferencesSheet(manifest: manifest, storageStore: pluginRuntime.host.storageStore) {
                pluginRuntime.host.dispatchAction(pluginId: manifest.id, actionId: "preferences_changed")
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("nt.requestPluginInstall"))) { note in
            guard let id = note.userInfo?["pluginId"] as? String else { return }
            if let entry = pluginRuntime.registryEntries.first(where: { $0.id == id }) {
                pendingInstall = entry
            }
        }
    }

    private func pluginRow(_ entry: RegistryEntry) -> some View {
        let enabled = pluginRuntime.isPluginEnabled(entry.id)
        let installedManifest = pluginRuntime.host.manifests.first(where: { $0.id == entry.id })
        let hasConfig = !(installedManifest?.preferences ?? []).isEmpty || !(installedManifest?.commands ?? []).isEmpty
        let firstShortcut = installedManifest?.commands?.first?.defaultShortcut
        let hasUpdate = pluginRuntime.hasUpdate(for: entry)
        let isInstalling = pluginRuntime.installingPluginId == entry.id
        let badgeMeta = Self.iconStyle(for: entry.id)

        return VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .center, spacing: 12) {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(LinearGradient(colors: badgeMeta.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(
                        Image(systemName: installedManifest?.icon ?? badgeMeta.symbol)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.5)
                    )
                    .frame(width: 34, height: 34)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(entry.name)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(MagnetiteColor.textPrimary)
                        if enabled {
                            Text("Active")
                                .font(.system(size: 9.5, weight: .semibold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(MagnetiteColor.equalizerGreen.opacity(0.16), in: Capsule())
                                .foregroundStyle(MagnetiteColor.equalizerGreen)
                        } else if entry.official == true {
                            Text("Official")
                                .font(.system(size: 9.5, weight: .medium))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.white.opacity(0.08), in: Capsule())
                                .foregroundStyle(MagnetiteColor.textSecondary)
                        }
                        if let shortcut = firstShortcut {
                            Text(shortcut)
                                .font(.system(size: 9.5, design: .monospaced))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 4))
                                .foregroundStyle(MagnetiteColor.textMuted)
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
                    HStack(spacing: 8) {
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
                                Image(systemName: "gearshape.fill")
                                    .font(.system(size: 12))
                                    .foregroundStyle(MagnetiteColor.textSecondary)
                                    .frame(width: 26, height: 26)
                                    .background(Color.white.opacity(0.08), in: Circle())
                            }
                            .buttonStyle(.plain)
                            .focusEffectDisabled()
                            .help("Configure \(entry.name)")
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

            if !entry.permissions.isEmpty {
                HStack(spacing: 6) {
                    Text("@\(entry.author) · v\(entry.latestVersion)")
                        .font(.system(size: 10))
                        .foregroundStyle(MagnetiteColor.textMuted)
                    Spacer()
                    ForEach(entry.permissions, id: \.self) { perm in
                        let allowed = pluginRuntime.host.permissionStore.isAllowed(pluginId: entry.id, permission: perm)
                        Button {
                            guard enabled else { return }
                            pluginRuntime.host.permissionStore.setPermission(perm, granted: !allowed, for: entry.id)
                        } label: {
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(enabled && allowed ? MagnetiteColor.equalizerGreen : Color.white.opacity(0.25))
                                    .frame(width: 5, height: 5)
                                Text(perm.rawValue)
                                    .font(.system(size: 9.5, design: .monospaced))
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                            .foregroundStyle(MagnetiteColor.textSecondary)
                        }
                        .buttonStyle(.plain)
                        .focusEffectDisabled()
                    }
                }
            }
        }
        .padding(12)
        .background(Color.white.opacity(enabled ? 0.055 : 0.035), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(Color.white.opacity(enabled ? 0.11 : 0.06), lineWidth: 0.75)
        )
    }

    private static func iconStyle(for id: String) -> (symbol: String, colors: [Color]) {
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
        default:
            return ("puzzlepiece.extension.fill", [Color(red: 99 / 255, green: 102 / 255, blue: 241 / 255), Color(red: 67 / 255, green: 56 / 255, blue: 202 / 255)])
        }
    }

    private func permissionApprovalSheet(_ entry: RegistryEntry) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Enable \"\(entry.name)\"?")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(MagnetiteColor.textPrimary)
            Text("Review capabilities declared in manifest.json. You can toggle individual permissions anytime.")
                .font(.system(size: 12))
                .foregroundStyle(MagnetiteColor.textSecondary)
            VStack(spacing: 6) {
                ForEach(entry.permissions, id: \.self) { perm in
                    HStack {
                        Text(perm.displayTitle)
                            .font(.system(size: 12, weight: .medium))
                        Spacer()
                        Text(perm.rawValue)
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(MagnetiteColor.textMuted)
                    }
                    .padding(8)
                    .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 8))
                }
            }
            HStack {
                Spacer()
                SoftPillButton(title: "Cancel") { pendingInstall = nil }
                PrimaryPillButton(title: "Approve & Enable") {
                    Task {
                        await pluginRuntime.installOrUpdate(entry: entry, approvedPermissions: entry.permissions)
                    }
                    pendingInstall = nil
                }
            }
        }
        .padding(20)
        .frame(width: 360)
        .background(Color(red: 20 / 255, green: 20 / 255, blue: 26 / 255))
        .preferredColorScheme(.dark)
    }
}
