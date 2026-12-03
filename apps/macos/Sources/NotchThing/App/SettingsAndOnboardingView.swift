import ServiceManagement
import SwiftUI

private enum SettingsCategory: String, CaseIterable, Identifiable {
    case appearance = "Appearance"
    case plugins = "Plugins"
    case behavior = "Behavior"
    case display = "Displays"
    case localMCP = "Advanced"
    case updates = "Updates"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .appearance: return "Style, material, and sizing"
        case .plugins: return "Choose which plugins appear in your notch"
        case .behavior: return "Interaction, shortcuts, and startup"
        case .display: return "Monitor placement and privacy"
        case .localMCP: return "Local MCP server and plugin development"
        case .updates: return "Signed and notarized releases"
        }
    }

    var keywords: String {
        switch self {
        case .appearance: return "interface appearance notch pill style width height radius material oled glass border glow equalizer idle"
        case .plugins: return "plugins registry store extensions permissions shortcuts slots music habit pocket notes"
        case .behavior: return "behavior hover delay collapse swipe launch login quick search spotlight mirror keyboard accessibility"
        case .display: return "display monitor cursor alignment fullscreen screen sharing privacy"
        case .localMCP: return "mcp local api claude codex cursor bearer token port developer hot reload"
        case .updates: return "update updates version sparkle release changelog download install"
        }
    }

    var icon: String {
        switch self {
        case .appearance: return "uiwindow.split.2x1"
        case .plugins: return "square.grid.2x2"
        case .behavior: return "bolt.fill"
        case .display: return "display"
        case .localMCP: return "terminal"
        case .updates: return "arrow.triangle.2.circlepath"
        }
    }

    var tint: Color {
        switch self {
        case .appearance: return .white
        case .plugins: return Color(red: 165 / 255, green: 180 / 255, blue: 252 / 255)
        case .behavior: return Color(red: 253 / 255, green: 186 / 255, blue: 116 / 255)
        case .display: return Color(red: 125 / 255, green: 211 / 255, blue: 252 / 255)
        case .localMCP: return Color(red: 233 / 255, green: 181 / 255, blue: 255 / 255)
        case .updates: return Color(red: 124 / 255, green: 192 / 255, blue: 1.0)
        }
    }
}

struct SettingsAndLicenseView: View {
    let licenseManager: LicenseManager
    let pluginRuntime: PluginRuntimeCoordinator
    let updateManager: UpdateManager

    @State private var selectedCategory: SettingsCategory = .appearance
    @State private var hoveredCategory: SettingsCategory?
    @State private var footerHovered = false
    @State private var searchText = ""
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var axTrusted = GlobalShortcutManager.isAccessibilityTrusted
    @Namespace private var sidebarNS

    private var filteredCategories: [SettingsCategory] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return SettingsCategory.allCases }
        return SettingsCategory.allCases.filter {
            $0.keywords.contains(q) || $0.rawValue.lowercased().contains(q)
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            detailPane
        }
        .frame(width: 790, height: 620)
        .background(SettingsPalette.windowBg)
        .ignoresSafeArea(.container, edges: .top)
        .preferredColorScheme(.dark)
        .focusEffectDisabled()
        .onAppear {
            launchAtLogin = SMAppService.mainApp.status == .enabled
            axTrusted = GlobalShortcutManager.isAccessibilityTrusted
            if pluginRuntime.pendingDeepLink != nil {
                selectedCategory = .plugins
            }
        }
        .onChange(of: pluginRuntime.pendingDeepLink) { _, route in
            if route != nil { select(.plugins) }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            axTrusted = GlobalShortcutManager.isAccessibilityTrusted
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("nt.selectPluginsTab"))) { _ in
            select(.plugins)
        }
        .onChange(of: searchText) { _, _ in
            if let first = filteredCategories.first, !filteredCategories.contains(selectedCategory) {
                select(first)
            }
        }
    }

    private func select(_ category: SettingsCategory) {
        guard category != selectedCategory else { return }
        withAnimation(MagnetiteMotion.subviewSlide) { selectedCategory = category }
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(MagnetiteColor.textMuted)
                TextField("Search Settings", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12.5))
                    .foregroundStyle(MagnetiteColor.textPrimary)
                    .focusEffectDisabled()
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(MagnetiteColor.textMuted)
                    }
                    .buttonStyle(.plain)
                    .focusEffectDisabled()
                    .accessibilityLabel("Clear search")
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6.5)
            .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.white.opacity(0.075), lineWidth: 0.75))

            VStack(alignment: .leading, spacing: 2) {
                ForEach(filteredCategories) { category in
                    sidebarItem(category)
                    if category == .display && searchText.isEmpty {
                        Rectangle()
                            .fill(SettingsPalette.divider)
                            .frame(height: 0.75)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 6)
                    }
                }
            }

            Spacer()

            sidebarFooter
        }
        .padding(.top, 44)
        .padding(.horizontal, 12)
        .padding(.bottom, 12)
        .frame(width: 214)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(SettingsPalette.sidebarBg)
        .overlay(alignment: .trailing) {
            Rectangle().fill(SettingsPalette.divider).frame(width: 0.75)
        }
    }

    private func sidebarItem(_ category: SettingsCategory) -> some View {
        let isSelected = selectedCategory == category
        let isHovered = hoveredCategory == category
        let activePluginCount = pluginRuntime.host.manifests.count + (pluginRuntime.musicEnabled ? 1 : 0)

        return Button { select(category) } label: {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(isSelected ? category.tint.opacity(0.2) : Color.white.opacity(0.06))
                    .overlay(
                        Image(systemName: category.icon)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(isSelected ? category.tint : MagnetiteColor.textSecondary)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(isSelected ? category.tint.opacity(0.38) : Color.white.opacity(0.07), lineWidth: 0.75)
                    )
                    .frame(width: 22, height: 22)

                Text(category.rawValue)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
                    .lineLimit(1)

                Spacer()

                if category == .plugins {
                    Text("\(activePluginCount)")
                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(MagnetiteColor.textMuted)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(Color.white.opacity(0.055), in: Capsule())
                } else if category == .updates, let newVer = updateManager.availableVersion {
                    Text(newVer)
                        .font(.system(size: 10, weight: .semibold).monospacedDigit())
                        .foregroundStyle(Color(red: 124 / 255, green: 192 / 255, blue: 1.0))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(SettingsPalette.activeBlue.opacity(0.22), in: Capsule())
                        .overlay(Capsule().strokeBorder(SettingsPalette.activeBlue.opacity(0.38), lineWidth: 0.75))
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color.white.opacity(0.095))
                        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75))
                        .matchedGeometryEffect(id: "settingsSidebarPill", in: sidebarNS)
                } else if isHovered {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.985))
        .focusEffectDisabled()
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.14)) {
                hoveredCategory = hovering ? category : (hoveredCategory == category ? nil : hoveredCategory)
            }
        }
    }

    private var sidebarFooter: some View {
        let hasUpdate = updateManager.availableVersion != nil
        return Button { select(.updates) } label: {
            HStack(spacing: 8) {
                Circle()
                    .fill(hasUpdate ? SettingsPalette.activeBlue : MagnetiteColor.equalizerGreen)
                    .shadow(color: (hasUpdate ? SettingsPalette.activeBlue : MagnetiteColor.equalizerGreen).opacity(0.7), radius: 4)
                    .frame(width: 7, height: 7)
                VStack(alignment: .leading, spacing: 1) {
                    Text("NotchThing")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(MagnetiteColor.textPrimary)
                    Text(hasUpdate
                         ? "Update \(updateManager.availableVersion ?? "") available"
                         : "\(updateManager.currentVersionLabel) · Up to date")
                        .font(.system(size: 10.5))
                        .foregroundStyle(hasUpdate ? Color(red: 124 / 255, green: 192 / 255, blue: 1.0) : MagnetiteColor.textMuted)
                }
                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 8)
            .background(footerHovered ? Color.white.opacity(0.05) : Color.clear, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(alignment: .top) { Rectangle().fill(SettingsPalette.divider).frame(height: 0.75) }
        }
        .buttonStyle(.plain)
        .focusEffectDisabled()
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.14)) { footerHovered = hovering }
        }
    }

    // MARK: - Detail Pane

    private var detailPane: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(selectedCategory.rawValue)
                    .font(.system(size: 15.5, weight: .semibold))
                    .foregroundStyle(MagnetiteColor.textPrimary)
                Text(selectedCategory.subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(MagnetiteColor.textMuted)
                Spacer()
                if selectedCategory == .appearance {
                    SoftPillButton(title: "Reset to Defaults") {
                        NotchSettingsDefaults.resetAppearance()
                    }
                    .focusEffectDisabled()
                }
            }
            .padding(.horizontal, 24)
            .frame(height: 54)
            .overlay(alignment: .bottom) { Rectangle().fill(SettingsPalette.divider).frame(height: 0.75) }

            if selectedCategory == .appearance {
                SettingsAppearancePane()
            } else {
                ScrollView(.vertical, showsIndicators: true) {
                    Group {
                        switch selectedCategory {
                        case .appearance: EmptyView()
                        case .plugins: SettingsPluginsPane(pluginRuntime: pluginRuntime)
                        case .behavior: SettingsBehaviorPane(launchAtLogin: $launchAtLogin, axTrusted: axTrusted)
                        case .display: SettingsDisplayPane()
                        case .localMCP: SettingsLocalMCPPane(pluginRuntime: pluginRuntime)
                        case .updates: SettingsUpdatesSection(updateManager: updateManager)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .padding(.horizontal, 24)
                    .padding(.top, 18)
                    .padding(.bottom, 28)
                }
                .id(selectedCategory)
            }
        }
    }
}
