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
        let isBuiltIn = entry.builtIn ?? false
        let installedManifest = pluginRuntime.host.manifests.first(where: { $0.id == entry.id })
        let hasConfig = !(installedManifest?.preferences ?? []).isEmpty || !(installedManifest?.commands ?? []).isEmpty
        let hasUpdate = pluginRuntime.hasUpdate(for: entry)
        let isInstalling = pluginRuntime.installingPluginId == entry.id
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(entry.name)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(MagnetiteColor.textPrimary)
                        if entry.official == true {
                            Text("Official")
                                .font(.system(size: 9.5, weight: .medium))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.white.opacity(0.08), in: Capsule())
                                .foregroundStyle(MagnetiteColor.textSecondary)
                        }
                    }
                    Text("@\(entry.author) · v\(entry.latestVersion)")
                        .font(.system(size: 10.5))
                        .foregroundStyle(MagnetiteColor.textMuted)
                }
                Spacer()
                if isInstalling {
                    ProgressView().controlSize(.small)
                } else if isBuiltIn {
                    Text("Built-in")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(MagnetiteColor.equalizerGreen)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(MagnetiteColor.equalizerGreen.opacity(0.14), in: Capsule())
                } else if enabled {
                    HStack(spacing: 6) {
                        if hasUpdate {
                            PrimaryPillButton(title: "Update") {
                                Task { await pluginRuntime.installOrUpdate(entry: entry, approvedPermissions: entry.permissions) }
                            }
                            .focusEffectDisabled()
                        }
                        if hasConfig, let manifest = installedManifest {
                            SoftPillButton(title: "Configure") {
                                configuringManifest = manifest
                            }
                            .focusEffectDisabled()
                        }
                        SoftPillButton(title: "Disable") {
                            pluginRuntime.setPluginEnabled(entry.id, enabled: false)
                        }
                        .focusEffectDisabled()
                    }
                } else {
                    PrimaryPillButton(title: "Enable") {
                        pendingInstall = entry
                    }
                    .focusEffectDisabled()
                }
            }

            Text(entry.description)
                .font(.system(size: 12))
                .foregroundStyle(MagnetiteColor.textSecondary)

            if !entry.permissions.isEmpty {
                HStack(spacing: 6) {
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
                                    .font(.system(size: 10, design: .monospaced))
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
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
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.07), lineWidth: 0.75)
        )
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
