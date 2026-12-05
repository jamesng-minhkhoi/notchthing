import SwiftUI

struct PluginPermissionConsentSheet: View {
    let entry: RegistryEntry
    let originLabel: String
    let isSandboxed: Bool
    let sourceCode: String?
    var allowedDomains: [String] = []
    let onCancel: () -> Void
    let onEnable: ([PluginPermission]) -> Void

    @State private var approved: Set<PluginPermission> = []
    @State private var showSource = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            permissionsBlock
            if let sourceCode, !sourceCode.isEmpty {
                sourcePreviewSection(sourceCode)
            }
            HStack {
                Spacer()
                SoftPillButton(title: "Cancel", action: onCancel)
                PrimaryPillButton(title: "Enable") {
                    onEnable(entry.permissions.filter { approved.contains($0) })
                }
            }
        }
        .padding(20)
        .frame(width: 400)
        .background(SettingsPalette.paper)
        .preferredColorScheme(.dark)
        .onAppear { approved = Set(entry.permissions) }
    }

    private var header: some View {
        HStack(spacing: 12) {
            let icon = SettingsPluginsPane.iconStyle(for: entry.id)
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(LinearGradient(colors: icon.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 34, height: 34)
                Image(systemName: icon.symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(MagnetiteColor.textPrimary)
                Text(entry.id)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(MagnetiteColor.textMuted)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(originLabel)
                        .font(.system(size: 11))
                        .foregroundStyle(MagnetiteColor.textSecondary)
                        .lineLimit(1)
                    if isSandboxed {
                        Text("Sandboxed")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(MagnetiteColor.warning)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(MagnetiteColor.warning.opacity(0.14), in: Capsule())
                    }
                }
            }
            Spacer()
        }
    }

    private var permissionsBlock: some View {
        Group {
            if entry.permissions.isEmpty && allowedDomains.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.shield")
                        .font(.system(size: 12))
                        .foregroundStyle(MagnetiteColor.success)
                    Text("No system permissions requested.")
                        .font(.system(size: 12))
                        .foregroundStyle(MagnetiteColor.textSecondary)
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(entry.permissions.enumerated()), id: \.element) { idx, perm in
                        SettingsRow(
                            title: perm.displayTitle,
                            subtitle: perm.rawValue,
                            isLast: idx == entry.permissions.count - 1 && allowedDomains.isEmpty
                        ) {
                            Toggle("", isOn: Binding(
                                get: { approved.contains(perm) },
                                set: { on in
                                    if on { approved.insert(perm) } else { approved.remove(perm) }
                                }
                            ))
                            .labelsHidden()
                            .toggleStyle(.settingsSwitch)
                            .focusEffectDisabled()
                        }
                    }
                    if !allowedDomains.isEmpty {
                        SettingsRow(
                            title: "Allowed domains",
                            subtitle: allowedDomains.joined(separator: ", "),
                            isLast: true
                        ) {
                            Image(systemName: "network")
                                .font(.system(size: 12))
                                .foregroundStyle(MagnetiteColor.textSecondary)
                        }
                    }
                }
                .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
    }

    private func sourcePreviewSection(_ code: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                withAnimation(MagnetiteMotion.snap) { showSource.toggle() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                        .font(.system(size: 10.5, weight: .semibold))
                    Text(showSource ? "Hide plugin.js" : "Inspect plugin.js")
                        .font(.system(size: 11.5, weight: .medium))
                    Spacer()
                    Image(systemName: showSource ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                }
                .foregroundStyle(MagnetiteColor.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .buttonStyle(.plain)
            .focusEffectDisabled()

            if showSource {
                ScrollView {
                    Text(code)
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(MagnetiteColor.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                        .padding(10)
                }
                .frame(maxHeight: 150)
                .background(Color.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            }
        }
    }
}
