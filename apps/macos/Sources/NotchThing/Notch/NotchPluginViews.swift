import SwiftUI

/// NotchOwl-style compact top pill switcher supporting Adaptive (Overview + Tabs), Single Tab, and Bento Grid modes.
struct NotchPluginTabBar: View {
    static let overviewTabId = "__notchthing_overview__"
    let pluginRuntime: PluginRuntimeCoordinator
    let onOpenPluginStore: () -> Void
    @AppStorage(NotchSettingsKey.hudLayoutMode) private var hudLayoutMode = NotchSettingsDefaults.hudLayoutMode
    @Namespace private var tabNS

    var body: some View {
        if hudLayoutMode != "bento" {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    if hudLayoutMode == "adaptive", pluginRuntime.host.manifests.count >= 2 {
                        tabButton(id: Self.overviewTabId, icon: "square.grid.2x2", title: "Overview")
                    }
                    if pluginRuntime.musicEnabled {
                        tabButton(id: PluginRuntimeCoordinator.musicPluginId, icon: "music.note", title: "Music")
                    }
                    ForEach(pluginRuntime.host.manifests) { manifest in
                        tabButton(id: manifest.id, icon: manifest.icon, title: manifest.shortName)
                    }
                    Button(action: onOpenPluginStore) {
                        Image(systemName: "plus")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(MagnetiteColor.textMuted)
                            .frame(width: 22, height: 22)
                            .background(Color.white.opacity(0.06), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .focusEffectDisabled()
                    .help("Browse NotchThing Plugins")
                }
            }
            .padding(.bottom, 4)
        }
    }

    private func tabButton(id: String, icon: String, title: String) -> some View {
        let isActive = pluginRuntime.activeTabId == id
        return Button {
            withAnimation(MagnetiteMotion.subviewSlide) {
                pluginRuntime.activeTabId = id
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .medium))
                Text(title)
                    .font(.system(size: 11, weight: isActive ? .semibold : .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(isActive ? Color.white : MagnetiteColor.textSecondary)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background {
                if isActive {
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.14))
                        .matchedGeometryEffect(id: "notchPluginPill", in: tabNS)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.97))
        .focusEffectDisabled()
    }
}

/// Renders either the 2-column Bento Overview or the active declarative JS plugin inside the expanded Notch HUD.
struct NotchActivePluginStage: View {
    let pluginRuntime: PluginRuntimeCoordinator
    let pluginId: String
    @AppStorage(NotchSettingsKey.hudGlowStyle) private var hudGlowStyle = NotchSettingsDefaults.hudGlowStyle
    @AppStorage(NotchSettingsKey.hudLayoutMode) private var hudLayoutMode = NotchSettingsDefaults.hudLayoutMode
    @AppStorage(NotchSettingsKey.statusSignalStyle) private var statusSignalStyle = NotchSettingsDefaults.statusSignalStyle
    @AppStorage(NotchSettingsKey.auraColorOverride) private var auraColorOverride = NotchSettingsDefaults.auraColorOverride

    private var showBento: Bool {
        hudLayoutMode == "bento" || (hudLayoutMode == "adaptive" && pluginId == NotchPluginTabBar.overviewTabId)
    }

    private var auraColor: Color {
        guard statusSignalStyle != "mono", hudGlowStyle != "obsidian", hudGlowStyle != "stealth" else {
            return hudGlowStyle == "obsidian" ? Color.white.opacity(0.12) : .clear
        }
        let token: NotchColorToken? = auraColorOverride == "auto"
            ? pluginRuntime.host.activeAccentColor(for: pluginId)
            : NotchColorToken(rawValue: auraColorOverride)
        let base: Color = switch token {
        case .purple: Color(red: 191 / 255, green: 90 / 255, blue: 242 / 255)
        case .amber: Color(red: 1.0, green: 159 / 255, blue: 10 / 255)
        case .blue: Color(red: 10 / 255, green: 132 / 255, blue: 1.0)
        case .green: Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255)
        case .red: Color(red: 1.0, green: 69 / 255, blue: 58 / 255)
        default: Color.white
        }
        return base.opacity(hudGlowStyle == "halo" ? 0.34 : 0.18)
    }

    var body: some View {
        let _ = pluginRuntime.host.renderRevision
        Group {
            if showBento {
                bentoOverview
            } else {
                singlePluginView(for: pluginId)
            }
        }
        .saturation(statusSignalStyle == "mono" || hudGlowStyle == "stealth" ? 0 : 1)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(auraColor, lineWidth: hudGlowStyle == "halo" ? 1.25 : 0.75)
                .allowsHitTesting(false)
        )
        .shadow(color: (hudGlowStyle == "halo" || hudGlowStyle == "glass") ? auraColor : .clear, radius: hudGlowStyle == "halo" ? 16 : 8, y: 2)
    }

    private var bentoOverview: some View {
        let cols = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
        let plugins = Array(pluginRuntime.host.manifests.prefix(4))
        return LazyVGrid(columns: cols, spacing: 8) {
            ForEach(plugins) { manifest in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 5) {
                        Image(systemName: manifest.icon)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(MagnetiteColor.textSecondary)
                        Text(manifest.shortName)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(MagnetiteColor.textPrimary)
                        Spacer()
                    }
                    singlePluginView(for: manifest.id)
                }
                .padding(9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75)
                )
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func singlePluginView(for targetId: String) -> some View {
        if let faultMessage = pluginRuntime.host.faultInfo(pluginId: targetId) {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(Color(red: 1.0, green: 159 / 255, blue: 10 / 255))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Plugin paused after repeated errors")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(MagnetiteColor.textPrimary)
                    Text(faultMessage)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(MagnetiteColor.textMuted)
                        .lineLimit(2)
                }
                Spacer()
                Button("Reload") {
                    pluginRuntime.host.resetFault(pluginId: targetId)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                Button("Disable") {
                    pluginRuntime.setPluginEnabled(targetId, enabled: false)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            .padding(10)
            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .padding(.vertical, 6)
        } else if targetId == "com.notchthing.file-shelf" {
            NotchFileShelfView(store: pluginRuntime.fileShelf) {
                pluginRuntime.host.dispatchAction(pluginId: targetId, actionId: "clear_all")
            }
            .padding(.vertical, 4)
        } else if let node = pluginRuntime.host.renderExpanded(pluginId: targetId) {
            NotchNodeRenderer(node: node) { actionId, payloadJSON in
                pluginRuntime.host.dispatchAction(
                    pluginId: targetId,
                    actionId: actionId,
                    payloadJSON: payloadJSON
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 4)
        } else if targetId.isEmpty {
            VStack(spacing: 8) {
                Text("No plugins enabled yet")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(MagnetiteColor.textPrimary)
                Text("Click + above to choose what lives in your notch")
                    .font(.system(size: 11))
                    .foregroundStyle(MagnetiteColor.textMuted)
            }
            .frame(maxWidth: .infinity, minHeight: 72)
        } else {
            Text("Plugin idle")
                .font(.system(size: 12))
                .foregroundStyle(MagnetiteColor.textMuted)
                .frame(maxWidth: .infinity, minHeight: 48)
        }
    }
}
