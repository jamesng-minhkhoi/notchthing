import SwiftUI

/// Resolves outer NotchEarShape reactive aura color generically from active plugin's `accentColor` token (OCP).
enum NotchAuraStyle {
    static func strokeColor(
        pluginRuntime: PluginRuntimeCoordinator,
        hudGlowStyle: String,
        statusSignalStyle: String,
        auraColorOverride: String
    ) -> Color {
        guard statusSignalStyle != "mono", hudGlowStyle != "stealth" else { return .clear }
        if hudGlowStyle == "obsidian" { return Color.white.opacity(0.14) }
        let token: NotchColorToken?
        if auraColorOverride != "auto" {
            token = NotchColorToken(rawValue: auraColorOverride)
        } else {
            token = pluginRuntime.host.activeAccentColor(for: pluginRuntime.activeTabId)
                ?? pluginRuntime.host.resolveCollapsedSlots()?.accentColor
        }
        let base = color(for: token)
        return base.opacity(hudGlowStyle == "halo" ? 0.52 : 0.24)
    }

    static func color(for token: NotchColorToken?) -> Color {
        switch token {
        case .purple: Color(red: 191 / 255, green: 90 / 255, blue: 242 / 255)
        case .amber: Color(red: 1.0, green: 159 / 255, blue: 10 / 255)
        case .blue: Color(red: 90 / 255, green: 200 / 255, blue: 250 / 255)
        case .green: Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255)
        case .red: Color(red: 1.0, green: 69 / 255, blue: 58 / 255)
        default: Color.white
        }
    }

    static func textValue(of node: NotchNode?) -> String? {
        guard let node else { return nil }
        switch node {
        case .text(let value, _, _, _, _, _): return value
        case .badge(let label, _, _): return label
        default: return nil
        }
    }
}

/// NotchOwl-style compact top pill switcher supporting Adaptive (Overview + Tabs), Single Tab, and Bento modes.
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

/// Renders either the 3A-2A Swiss Precision Hairline Overview or the active plugin inside the expanded HUD.
struct NotchActivePluginStage: View {
    let pluginRuntime: PluginRuntimeCoordinator
    let pluginId: String
    @AppStorage(NotchSettingsKey.hudGlowStyle) private var hudGlowStyle = NotchSettingsDefaults.hudGlowStyle
    @AppStorage(NotchSettingsKey.hudLayoutMode) private var hudLayoutMode = NotchSettingsDefaults.hudLayoutMode
    @AppStorage(NotchSettingsKey.statusSignalStyle) private var statusSignalStyle = NotchSettingsDefaults.statusSignalStyle

    private var showOverview: Bool {
        hudLayoutMode == "bento" || (hudLayoutMode == "adaptive" && pluginId == NotchPluginTabBar.overviewTabId)
    }

    var body: some View {
        let _ = pluginRuntime.host.renderRevision
        Group {
            if showOverview {
                swissHairlineOverview
            } else {
                singlePluginView(for: pluginId)
            }
        }
        .saturation(statusSignalStyle == "mono" || hudGlowStyle == "stealth" ? 0 : 1)
    }

    /// 3A-2A · Swiss Precision Editorial Hairline Grid (non-lazy, zero NSHostingView layout recursion).
    private var swissHairlineOverview: some View {
        let items = Array(pluginRuntime.host.manifests.prefix(4))
        let rows: [[PluginManifest]] = stride(from: 0, to: items.count, by: 2).map {
            Array(items[$0..<min($0 + 2, items.count)])
        }
        let hairline = Color.white.opacity(0.08)

        return VStack(spacing: 0) {
            Rectangle().fill(hairline).frame(height: 0.5)
            ForEach(Array(rows.enumerated()), id: \.offset) { rowIdx, pair in
                HStack(spacing: 0) {
                    overviewCell(for: pair[0])
                    if pair.count > 1 {
                        Rectangle().fill(hairline).frame(width: 0.5)
                        overviewCell(for: pair[1])
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                if rowIdx < rows.count - 1 {
                    Rectangle().fill(hairline).frame(height: 0.5)
                }
            }
            Rectangle().fill(hairline).frame(height: 0.5)
        }
        .padding(.vertical, 2)
    }

    private func overviewCell(for manifest: PluginManifest) -> some View {
        let collapsed = pluginRuntime.host.collapsedRender(for: manifest.id)
        let isActive = collapsed != nil
        let accent = NotchAuraStyle.color(for: collapsed?.accentColor)
        let primaryMetric = NotchAuraStyle.textValue(of: collapsed?.right)
            ?? NotchAuraStyle.textValue(of: collapsed?.left)
            ?? "Ready"
        let subLabel = NotchAuraStyle.textValue(of: collapsed?.left) ?? manifest.name

        return Button {
            withAnimation(MagnetiteMotion.subviewSlide) {
                pluginRuntime.activeTabId = manifest.id
            }
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    if isActive {
                        Circle()
                            .fill(accent)
                            .frame(width: 5, height: 5)
                    }
                    Text(manifest.shortName.uppercased())
                        .font(.system(size: 9.5, weight: .semibold))
                        .tracking(0.5)
                        .foregroundStyle(isActive ? accent : MagnetiteColor.textMuted)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 8.5, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.28))
                }
                Text(primaryMetric)
                    .font(.system(size: 15, weight: isActive ? .semibold : .medium, design: .monospaced))
                    .foregroundStyle(isActive ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
                    .lineLimit(1)
                Text(subLabel)
                    .font(.system(size: 10.5))
                    .foregroundStyle(MagnetiteColor.textMuted)
                    .lineLimit(1)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.985))
        .focusEffectDisabled()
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
            .padding(.vertical, 4)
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
