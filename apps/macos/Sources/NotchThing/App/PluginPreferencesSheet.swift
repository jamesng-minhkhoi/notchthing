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
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: manifest.icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(MagnetiteColor.textPrimary)
                    .frame(width: 30, height: 30)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(manifest.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(MagnetiteColor.textPrimary)
                    Text("v\(manifest.version) · @\(manifest.author)")
                        .font(.system(size: 11))
                        .foregroundStyle(MagnetiteColor.textMuted)
                }
                Spacer()
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let prefs = manifest.preferences, !prefs.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Preferences")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(MagnetiteColor.textSecondary)
                            ForEach(prefs) { spec in
                                preferenceRow(spec)
                            }
                        }
                    }

                    if !manifest.permissions.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Permissions")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(MagnetiteColor.textSecondary)
                            ForEach(manifest.permissions, id: \.self) { perm in
                                HStack {
                                    Text(perm.displayTitle)
                                        .font(.system(size: 12))
                                        .foregroundStyle(MagnetiteColor.textPrimary)
                                    Spacer()
                                    Toggle("", isOn: Binding(
                                        get: { permissionValues[perm] ?? permissionStore.isAllowed(pluginId: manifest.id, permission: perm) },
                                        set: { permissionValues[perm] = $0 }
                                    ))
                                    .labelsHidden()
                                    .toggleStyle(.switch)
                                }
                                .padding(8)
                                .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 8))
                            }
                        }
                    }

                    if let commands = manifest.commands, !commands.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Global Shortcuts")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(MagnetiteColor.textSecondary)
                            ForEach(commands) { cmd in
                                HStack {
                                    Text(cmd.title)
                                        .font(.system(size: 12))
                                        .foregroundStyle(MagnetiteColor.textPrimary)
                                    Spacer()
                                    Text(cmd.defaultShortcut ?? "Unbound")
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundStyle(MagnetiteColor.textSecondary)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 5))
                                }
                                .padding(8)
                                .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 8))
                            }
                        }
                    }
                }
            }
            .frame(maxHeight: 300)

            HStack {
                Spacer()
                SoftPillButton(title: "Cancel") { dismiss() }
                PrimaryPillButton(title: "Save") {
                    commitChanges()
                    onSave()
                    dismiss()
                }
            }
        }
        .padding(20)
        .frame(width: 400)
        .background(Color(red: 20 / 255, green: 20 / 255, blue: 26 / 255))
        .preferredColorScheme(.dark)
        .onAppear(perform: loadInitialValues)
    }

    @ViewBuilder
    private func preferenceRow(_ spec: PluginPreferenceSpec) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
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
                Spacer()
                if spec.type == "toggle" || spec.type == "boolean" {
                    Toggle("", isOn: Binding(
                        get: { boolValues[spec.key] ?? false },
                        set: { boolValues[spec.key] = $0 }
                    ))
                    .labelsHidden()
                    .toggleStyle(.switch)
                }
            }

            if let desc = spec.description, !desc.isEmpty {
                Text(desc)
                    .font(.system(size: 11))
                    .foregroundStyle(MagnetiteColor.textMuted)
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
            case "select":
                Picker("", selection: Binding(
                    get: { stringValues[spec.key] ?? (spec.options?.first ?? "") },
                    set: { stringValues[spec.key] = $0 }
                )) {
                    ForEach(spec.options ?? [], id: \.self) { opt in
                        Text(spec.optionLabels?[opt] ?? opt.replacingOccurrences(of: "_", with: " ").capitalized).tag(opt)
                    }
                }
                .labelsHidden()
            case "toggle", "boolean":
                EmptyView()
            default:
                TextField("Value", text: Binding(
                    get: { stringValues[spec.key] ?? "" },
                    set: { stringValues[spec.key] = $0 }
                ))
                .textFieldStyle(.roundedBorder)
            }
        }
        .padding(10)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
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
                storageStore.setPreference(
                    pluginId: manifest.id,
                    key: spec.key,
                    value: .string(stringValues[spec.key] ?? ""),
                    isSecret: true
                )
            case "number":
                storageStore.setPreference(
                    pluginId: manifest.id,
                    key: spec.key,
                    value: .number(numberValues[spec.key] ?? 0)
                )
            case "toggle", "boolean":
                storageStore.setPreference(
                    pluginId: manifest.id,
                    key: spec.key,
                    value: .bool(boolValues[spec.key] ?? false)
                )
            default:
                storageStore.setPreference(
                    pluginId: manifest.id,
                    key: spec.key,
                    value: .string(stringValues[spec.key] ?? "")
                )
            }
        }
    }
}
