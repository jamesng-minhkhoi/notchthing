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
        if auraColorOverride != "auto", let manualToken = NotchColorToken(rawValue: auraColorOverride) {
            return color(for: manualToken).opacity(hudGlowStyle == "halo" ? 0.52 : 0.24)
        }
        if hudGlowStyle == "obsidian" { return .clear }
        let token = pluginRuntime.host.activeAccentColor(for: pluginRuntime.activeTabId)
            ?? pluginRuntime.host.resolveCollapsedSlots()?.accentColor
        return color(for: token).opacity(hudGlowStyle == "halo" ? 0.52 : 0.24)
    }

    static func rimWidth(
        expanded: Bool,
        isDraggingOver: Bool,
        rimStyle: String,
        hudGlowStyle: String
    ) -> CGFloat {
        if isDraggingOver { return 1.5 }
        if rimStyle != "none" { return 1.0 }
        return (expanded && hudGlowStyle == "glass") ? 1.0 : 0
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

/// NotchOwl-style split top navigator with MacBook Touch Bar Control Strip overflow & hardware camera safe-zone awareness.
struct NotchPluginTabBar: View {
    static let overviewTabId = "__notchthing_overview__"
    private static let overflowThreshold = 5
    private static let compactIconLimit = 4

    let pluginRuntime: PluginRuntimeCoordinator
    let isWideOverview: Bool
    let hasHardwareNotch: Bool
    @Binding var isExpandedStrip: Bool
    let onOpenPluginStore: () -> Void
    @AppStorage(NotchSettingsKey.hudLayoutMode) private var hudLayoutMode = NotchSettingsDefaults.hudLayoutMode
    @AppStorage(NotchSettingsKey.expandedWidth) private var expandedWidth = NotchSettingsDefaults.expandedWidth

    private var compactStripWidth: CGFloat {
        isWideOverview ? 184 : min(184, max(96, CGFloat(expandedWidth) - 220))
    }

    private struct TabItem: Identifiable {
        let id: String
        let icon: String
        let title: String
    }

    private var allTabs: [TabItem] {
        var items: [TabItem] = []
        if pluginRuntime.musicEnabled {
            items.append(TabItem(id: PluginRuntimeCoordinator.musicPluginId, icon: "music.note", title: "Music"))
        }
        items.append(contentsOf: pluginRuntime.host.manifests.map { TabItem(id: $0.id, icon: $0.icon, title: $0.shortName) })
        return items
    }

    private var hasOverflow: Bool { allTabs.count > Self.overflowThreshold }
    private var stripExpanded: Bool { hasOverflow && isExpandedStrip }
    private var showOverviewButton: Bool { hudLayoutMode != "single" && allTabs.count >= 2 }

    var body: some View {
        HStack(spacing: 8) {
            if showOverviewButton && !stripExpanded {
                overviewButton
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }
            if stripExpanded {
                Spacer(minLength: 0)
            } else if isWideOverview && hasHardwareNotch {
                Spacer(minLength: 186)
            } else {
                Spacer(minLength: 12)
            }
            HStack(spacing: 6) {
                HStack(spacing: 2) {
                    if hasOverflow {
                        chevronToggleButton
                    }
                    if stripExpanded {
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 2) { expandedTabPills(isDragging: false) }
                            TouchBarDraggableStrip { isDragging in expandedTabPills(isDragging: isDragging) }
                        }
                    } else if hasOverflow {
                        TouchBarDraggableStrip { isDragging in
                            compactTabPills(isDragging: isDragging)
                        }
                        .frame(width: compactStripWidth)
                    } else {
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 2) { compactTabPills(isDragging: false) }
                            TouchBarDraggableStrip { isDragging in compactTabPills(isDragging: isDragging) }
                        }
                    }
                }
                .padding(2)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color.white.opacity(stripExpanded ? 0.12 : 0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Color.white.opacity(stripExpanded ? 0.18 : 0.09), lineWidth: 0.5)
                )

                Button(action: onOpenPluginStore) {
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(MagnetiteColor.textSecondary)
                        .frame(width: 22, height: 22)
                        .background(Color.white.opacity(0.08), in: Circle())
                }
                .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.94))
                .focusEffectDisabled()
                .help("Browse NotchThing Plugins")
            }
        }
        .frame(height: 28)
        .padding(.bottom, 6)
        .animation(MagnetiteMotion.morph, value: pluginRuntime.activeTabId)
        .animation(MagnetiteMotion.morph, value: stripExpanded)
    }

    private var chevronToggleButton: some View {
        Button {
            withAnimation(MagnetiteMotion.morph) {
                isExpandedStrip.toggle()
            }
        } label: {
            Image(systemName: stripExpanded ? "chevron.right" : "chevron.left")
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(stripExpanded ? Color.white : MagnetiteColor.textSecondary)
                .frame(width: 20, height: 22)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Color.white.opacity(stripExpanded ? 0.18 : 0.08))
                )
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.92))
        .focusEffectDisabled()
        .help(stripExpanded ? "Collapse Plugin Strip" : "Expand All Plugins")
    }

    @ViewBuilder
    private func compactTabPills(isDragging: Bool) -> some View {
        ForEach(allTabs) { item in
            let isActive = pluginRuntime.activeTabId == item.id
            TouchBarDraggableTabPill(
                icon: item.icon,
                title: item.title,
                isActive: isActive,
                showTitle: isActive,
                isDragging: isDragging
            ) {
                withAnimation(MagnetiteMotion.morph) {
                    pluginRuntime.activeTabId = item.id
                }
            }
        }
    }

    @ViewBuilder
    private func expandedTabPills(isDragging: Bool) -> some View {
        ForEach(allTabs) { item in
            TouchBarDraggableTabPill(
                icon: item.icon,
                title: item.title,
                isActive: pluginRuntime.activeTabId == item.id,
                isDragging: isDragging
            ) {
                withAnimation(MagnetiteMotion.morph) {
                    pluginRuntime.activeTabId = item.id
                    isExpandedStrip = false
                }
            }
        }
    }

    private var overviewButton: some View {
        let isActive = pluginRuntime.activeTabId == Self.overviewTabId
        return Button {
            withAnimation(MagnetiteMotion.morph) {
                pluginRuntime.activeTabId = Self.overviewTabId
            }
        } label: {
            HStack(spacing: isActive ? 5 : 0) {
                Image(systemName: "square.grid.2x2")
                    .font(.system(size: 10, weight: .semibold))
                if isActive {
                    Text("Overview")
                        .font(.system(size: 11, weight: .semibold))
                        .lineLimit(1)
                        .transition(.opacity.combined(with: .scale(scale: 0.88, anchor: .leading)))
                }
            }
            .foregroundStyle(isActive ? Color.white : MagnetiteColor.textSecondary)
            .padding(.horizontal, isActive ? 10 : 8)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Color.white.opacity(isActive ? 0.18 : 0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(Color.white.opacity(isActive ? 0.20 : 0.09), lineWidth: 0.5)
            )
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.96))
        .focusEffectDisabled()
        .help("Overview")
    }
}

/// Renders either the 3A-2A Swiss Precision Hairline Overview or the active plugin inside the expanded HUD.
struct NotchActivePluginStage: View {
    let pluginRuntime: PluginRuntimeCoordinator
    let pluginId: String
    @AppStorage(NotchSettingsKey.hudGlowStyle) private var hudGlowStyle = NotchSettingsDefaults.hudGlowStyle
    @AppStorage(NotchSettingsKey.statusSignalStyle) private var statusSignalStyle = NotchSettingsDefaults.statusSignalStyle

    private var showOverview: Bool {
        pluginId == NotchPluginTabBar.overviewTabId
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
            .transition(MagnetiteMotion.silkContentTransition)
            .animation(MagnetiteMotion.sequoiaSilk, value: pluginRuntime.host.renderRevision)
            .animation(MagnetiteMotion.sequoiaSilk, value: targetId)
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
