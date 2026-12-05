import SwiftUI

/// 48pt plugin row: icon tile, name + inline description, placement menu (the non-drag pin path),
/// optional Update pill, and the enable switch. Wiring stays in `SettingsPluginsPane` via closures.
struct SettingsPluginRow: View {
    let entry: RegistryEntry
    let pluginRuntime: PluginRuntimeCoordinator
    var isLast: Bool = false
    let onRequestEnable: () -> Void
    let onPreferences: (PluginManifest) -> Void
    let onUpdate: () -> Void

    private var host: PluginHostManager { pluginRuntime.host }

    var body: some View {
        let enabled = pluginRuntime.isPluginEnabled(entry.id)
        let manifest = pluginRuntime.manifestForOptions(entry: entry)
        let configurable = enabled ? configurableManifest(manifest) : nil

        HStack(spacing: 12) {
            iconTile(manifest)
            HStack(spacing: 16) {
                nameAndDescription
                Spacer(minLength: 8)
                trailingControls(enabled: enabled, configurable: configurable)
            }
            .frame(height: 48)
            .overlay(alignment: .bottom) { if !isLast { SettingsRule() } }
        }
        .padding(.horizontal, 16)
        .contentShape(Rectangle())
        .contextMenu {
            if let configurable {
                Button("Preferences…") { onPreferences(configurable) }
            }
            if enabled { placementMenuItems }
        }
    }

    private func configurableManifest(_ manifest: PluginManifest?) -> PluginManifest? {
        guard let manifest else { return nil }
        let hasConfig = !(manifest.preferences ?? []).isEmpty
            || !(manifest.commands ?? []).isEmpty
            || !manifest.permissions.isEmpty
        return hasConfig ? manifest : nil
    }

    private func iconTile(_ manifest: PluginManifest?) -> some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(SettingsPalette.tile)
            .frame(width: 28, height: 28)
            .overlay(
                Image(systemName: manifest?.icon ?? "puzzlepiece.extension")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(SettingsPalette.ink)
            )
            .accessibilityHidden(true)
    }

    private var nameAndDescription: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(entry.name)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(SettingsPalette.ink)
                .lineLimit(1)
                .layoutPriority(1)
            if let origin = entry.originLabel, entry.official != true {
                Text(origin)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(SettingsPalette.muted)
                    .lineLimit(1)
            }
            Text(entry.description)
                .font(.system(size: 12))
                .foregroundStyle(SettingsPalette.muted)
                .lineLimit(1)
                .truncationMode(.tail)
                .help(entry.description)
        }
    }

    @ViewBuilder
    private func trailingControls(enabled: Bool, configurable: PluginManifest?) -> some View {
        if pluginRuntime.installingPluginIds.contains(entry.id) {
            ProgressView().controlSize(.small).tint(SettingsPalette.ink)
        } else {
            if enabled && pluginRuntime.hasUpdate(for: entry) {
                SettingsSecondaryPill(title: "Update", action: onUpdate)
            }
            if enabled { placementMenu(configurable: configurable) }
            Toggle("\(entry.name) enabled", isOn: Binding(
                get: { enabled },
                set: { next in
                    if next { onRequestEnable() } else { pluginRuntime.setPluginEnabled(entry.id, enabled: false) }
                }
            ))
            .labelsHidden()
            .toggleStyle(.settingsSwitch)
        }
    }

    // MARK: - Placement menu

    private func placementMenu(configurable: PluginManifest?) -> some View {
        let placement = SettingsPinning.placement(for: entry.id, in: host)
        return Menu {
            placementMenuItems
            if let configurable {
                Divider()
                Button("Preferences…") { onPreferences(configurable) }
            }
        } label: {
            ZStack(alignment: .trailing) {
                SettingsMenuLabel(text: placement.text, color: placement.isPinned ? SettingsPalette.accent : SettingsPalette.muted)
                    .id(placement.text)
                    .transition(.settingsTextSwap)
            }
            .animation(MagnetiteMotion.snap, value: placement.text)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .focusEffectDisabled()
        .accessibilityLabel("\(entry.name) placement")
        .accessibilityValue(placement.text)
    }

    @ViewBuilder
    private var placementMenuItems: some View {
        let side = SettingsPinning.side(of: entry.id, in: host)
        if SettingsPinning.manifest(for: entry.id, in: host) != nil {
            ForEach(PinSide.allCases, id: \.self) { pinSide in
                Button {
                    withAnimation(MagnetiteMotion.expand) { _ = SettingsPinning.pin(entry.id, to: pinSide, in: host) }
                } label: {
                    checkLabel(pinSide == .left ? "Pin left" : "Pin right", checked: side == pinSide)
                }
                .disabled(!SettingsPinning.canPin(entry.id, to: pinSide, in: host))
            }
            Button {
                withAnimation(MagnetiteMotion.expand) { _ = SettingsPinning.unpin(entry.id, in: host) }
            } label: {
                checkLabel("Not pinned", checked: side == nil)
            }
            Divider()
        }
        Section("Collapsed mode") {
            modeButton(.smartPriority, "Automatic")
            modeButton(.autoCycle, "Rotate")
            modeButton(.userPinned, "Pinned")
        }
    }

    private func modeButton(_ mode: CollapsedSlotMode, _ title: String) -> some View {
        Button {
            withAnimation(MagnetiteMotion.snap) { host.collapsedMode = mode }
        } label: {
            checkLabel(title, checked: host.collapsedMode == mode)
        }
    }

    @ViewBuilder
    private func checkLabel(_ title: String, checked: Bool) -> some View {
        if checked { Label(title, systemImage: "checkmark") } else { Text(title) }
    }
}
