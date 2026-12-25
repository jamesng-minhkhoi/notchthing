import SwiftUI

/// Auto-generated native preferences & shortcuts sheet driven by `manifest.preferences[]` & `manifest.commands[]`.
struct PluginPreferencesSheet: View {
    let manifest: PluginManifest
    let storageStore: PluginStorageStore
    let permissionStore: PluginPermissionStore
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var stringValues: [String: String] = [:]
    @State private var numberValues: [String: Double] = [:]
    @State private var boolValues: [String: Bool] = [:]
    @State private var permissionValues: [PluginPermission: Bool] = [:]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 11) {
                Image(systemName: manifest.icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(PluginAccent.color(for: manifest.id).opacity(0.24), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75))
                VStack(alignment: .leading, spacing: 2) {
                    Text(manifest.name)
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(MagnetiteColor.textPrimary)
                    Text("v\(manifest.version) · @\(manifest.author)")
                        .font(.system(size: 11))
                        .foregroundStyle(MagnetiteColor.textMuted)
                }
                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .overlay(alignment: .bottom) { Rectangle().fill(SettingsPalette.divider).frame(height: 0.75) }

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let prefs = manifest.preferences, !prefs.isEmpty {
                        SettingsSection(title: "Preferences") {
                            SettingsGroupBox {
                                ForEach(Array(prefs.enumerated()), id: \.element.id) { idx, spec in
                                    preferenceRow(spec, isLast: idx == prefs.count - 1)
                                }
                            }
                        }
                    }

                    if Edition.isAppStore, manifest.permissions.contains(.processes) { ToolFoldersSection() }

                    if !manifest.permissions.isEmpty {
                        SettingsSection(title: "Permissions") {
                            SettingsGroupBox {
                                ForEach(Array(manifest.permissions.enumerated()), id: \.element) { idx, perm in
                                    SettingsRow(title: perm.displayTitle, isLast: idx == manifest.permissions.count - 1) {
                                        Toggle("", isOn: Binding(
                                            get: { permissionValues[perm] ?? permissionStore.isAllowed(pluginId: manifest.id, permission: perm) },
                                            set: { permissionValues[perm] = $0 }
                                        ))
                                        .labelsHidden()
                                        .toggleStyle(.settingsSwitch)
                                        .focusEffectDisabled()
                                    }
                                }
                            }
                        }
                    }

                    if let commands = manifest.commands, !commands.isEmpty {
                        SettingsSection(title: "Keyboard Shortcuts") {
                            SettingsGroupBox {
                                ForEach(Array(commands.enumerated()), id: \.element.id) { idx, cmd in
                                    SettingsRow(title: cmd.title, isLast: idx == commands.count - 1) {
                                        Text(cmd.defaultShortcut ?? "Unbound")
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundStyle(MagnetiteColor.textSecondary)
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 3)
                                            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                                            .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).strokeBorder(Color.white.opacity(0.1), lineWidth: 0.5))
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(18)
            }
            .frame(maxHeight: 330)

            HStack(spacing: 8) {
                Spacer()
                SoftPillButton(title: "Cancel") { dismiss() }
                PrimaryPillButton(title: "Save") {
                    commitChanges()
                    onSave()
                    dismiss()
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Color.white.opacity(0.02))
            .overlay(alignment: .top) { Rectangle().fill(SettingsPalette.divider).frame(height: 0.75) }
        }
        .frame(width: 410)
        .background(Color(red: 20 / 255, green: 20 / 255, blue: 26 / 255))
        .preferredColorScheme(.dark)
        .onAppear(perform: loadInitialValues)
    }

    @ViewBuilder
    private func preferenceRow(_ spec: PluginPreferenceSpec, isLast: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(spec.title)
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(MagnetiteColor.textPrimary)
                        if spec.type == "secret" {
                            Label("Keychain", systemImage: "lock.fill")
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundStyle(MagnetiteColor.equalizerGreen)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(MagnetiteColor.equalizerGreen.opacity(0.14), in: Capsule())
                        }
                    }
                    if let desc = spec.description, !desc.isEmpty {
                        Text(desc)
                            .font(.system(size: 11))
                            .foregroundStyle(MagnetiteColor.textMuted)
                    }
                }
                Spacer(minLength: 8)
                if spec.type == "toggle" || spec.type == "boolean" {
                    Toggle("", isOn: Binding(
                        get: { boolValues[spec.key] ?? false },
                        set: { boolValues[spec.key] = $0 }
                    ))
                    .labelsHidden()
                    .toggleStyle(.settingsSwitch)
                    .focusEffectDisabled()
                } else if spec.type == "select" {
                    Picker("", selection: Binding(
                        get: { stringValues[spec.key] ?? (spec.options?.first ?? "") },
                        set: { stringValues[spec.key] = $0 }
                    )) {
                        ForEach(spec.options ?? [], id: \.self) { opt in
                            Text(spec.optionLabels?[opt] ?? opt.replacingOccurrences(of: "_", with: " ").capitalized).tag(opt)
                        }
                    }
                    .labelsHidden()
                    .frame(maxWidth: 170)
                }
            }

            switch spec.type {
            case "secret":
                SecureField("Enter secret…", text: Binding(
                    get: { stringValues[spec.key] ?? "" },
                    set: { stringValues[spec.key] = $0 }
                ))
                .textFieldStyle(.roundedBorder)
            case "number":
                HStack(spacing: 8) {
                    TextField("Value", value: Binding(
                        get: { numberValues[spec.key] ?? 0 },
                        set: { numberValues[spec.key] = $0 }
                    ), format: .number)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 90)
                    Stepper("", value: Binding(
                        get: { numberValues[spec.key] ?? 0 },
                        set: { numberValues[spec.key] = $0 }
                    ), step: 1)
                    .labelsHidden()
                }
            case "select", "toggle", "boolean":
                EmptyView()
            default:
                TextField("Value", text: Binding(
                    get: { stringValues[spec.key] ?? "" },
                    set: { stringValues[spec.key] = $0 }
                ))
                .textFieldStyle(.roundedBorder)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .overlay(alignment: .bottom) {
            if !isLast {
                Rectangle().fill(SettingsPalette.divider).frame(height: 0.75).padding(.leading, 14)
            }
        }
    }

    private func loadInitialValues() {
        let specs = manifest.preferences ?? []
        let resolved = storageStore.allPreferences(pluginId: manifest.id, specs: specs)
        for spec in specs {
            switch resolved[spec.key] {
            case .string(let s): stringValues[spec.key] = s
            case .number(let n): numberValues[spec.key] = n
            case .bool(let b): boolValues[spec.key] = b
            default: break
            }
        }
        for perm in manifest.permissions {
            permissionValues[perm] = permissionStore.isAllowed(pluginId: manifest.id, permission: perm)
        }
    }

    private func commitChanges() {
        for (perm, granted) in permissionValues {
            permissionStore.setPermission(perm, granted: granted, for: manifest.id)
        }
        for spec in manifest.preferences ?? [] {
            switch spec.type {
            case "secret":
                storageStore.setPreference(pluginId: manifest.id, key: spec.key, value: .string(stringValues[spec.key] ?? ""), isSecret: true)
            case "number":
                storageStore.setPreference(pluginId: manifest.id, key: spec.key, value: .number(numberValues[spec.key] ?? 0))
            case "toggle", "boolean":
                storageStore.setPreference(pluginId: manifest.id, key: spec.key, value: .bool(boolValues[spec.key] ?? false))
            default:
                storageStore.setPreference(pluginId: manifest.id, key: spec.key, value: .string(stringValues[spec.key] ?? ""))
            }
        }
    }
}
