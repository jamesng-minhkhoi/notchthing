import ServiceManagement
import SwiftUI

enum SettingsCategory: String, CaseIterable, Identifiable {
    case appearance = "Appearance"
    case plugins = "Plugins"
    case behavior = "Behavior"
    case display = "Displays"
    case localMCP = "Advanced"
    case updates = "Updates"

    var id: String { rawValue }

    /// Heading line 2: one real sentence describing the pane.
    var summary: String {
        switch self {
        case .appearance: return "Shape, surface and size of your notch."
        case .plugins: return "Drag one onto the notch to pin it."
        case .behavior: return "How the notch answers hovers, swipes and keys."
        case .display: return "Which screen shows it, and when it hides."
        case .localMCP: return "Local MCP server and plugin development."
        case .updates: return "Signed, notarized releases, installed quietly."
        }
    }

    var keywords: String {
        switch self {
        case .appearance: return "interface appearance notch pill style width height radius material oled glass border glow equalizer idle"
        case .plugins: return "plugins registry store extensions permissions shortcuts slots music habit pocket notes pin pinned collapsed"
        case .behavior: return "behavior hover delay collapse swipe launch login quick search spotlight mirror keyboard accessibility"
        case .display: return "display monitor cursor alignment fullscreen screen sharing privacy"
        case .localMCP: return "mcp local api claude codex cursor bearer token port developer hot reload"
        case .updates: return "update updates version sparkle release changelog download install"
        }
    }

    var icon: String {
        switch self {
        case .appearance: return "macwindow"
        case .plugins: return "square.grid.2x2"
        case .behavior: return "bolt"
        case .display: return "display"
        case .localMCP: return "apple.terminal"
        case .updates: return "arrow.triangle.2.circlepath"
        }
    }
}

struct SettingsAndLicenseView: View {
    let licenseManager: LicenseManager
    let pluginRuntime: PluginRuntimeCoordinator
    let updateManager: UpdateManager

    @State private var selectedCategory: SettingsCategory = .appearance
    @State private var hoveredCategory: SettingsCategory?
    @State private var searchOpen = false
    @State private var searchText = ""
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var axTrusted = GlobalShortcutManager.isAccessibilityTrusted

    private var filteredCategories: [SettingsCategory] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return SettingsCategory.allCases }
        return SettingsCategory.allCases.filter {
            $0.keywords.contains(q) || $0.rawValue.lowercased().contains(q)
        }
    }

    private var activePluginCount: Int {
        pluginRuntime.host.manifests.count + (pluginRuntime.musicEnabled ? 1 : 0)
    }

    var body: some View {
        HStack(spacing: 0) {
            rail
            VStack(spacing: 0) {
                ZStack(alignment: .top) {
                    pane(selectedCategory)
                        .id(selectedCategory)
                        .transition(MagnetiteMotion.silkContentTransition)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding(.top, 12)
                footer
            }
            .padding(.trailing, 12)
        }
        .frame(width: 790, height: 620)
        .background(SettingsPalette.paper)
        .ignoresSafeArea()
        .tint(SettingsPalette.ink)
        .preferredColorScheme(.dark)
        .focusEffectDisabled()
        .onAppear {
            launchAtLogin = SMAppService.mainApp.status == .enabled
            axTrusted = GlobalShortcutManager.isAccessibilityTrusted
            if pluginRuntime.pendingDeepLink != nil { selectedCategory = .plugins }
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

    // MARK: - Panes

    @ViewBuilder
    private func pane(_ category: SettingsCategory) -> some View {
        switch category {
        case .appearance:
            SettingsAppearancePane()
        case .plugins:
            SettingsPluginsPane(pluginRuntime: pluginRuntime)
        case .behavior:
            headed(category) { SettingsBehaviorPane(launchAtLogin: $launchAtLogin, axTrusted: axTrusted) }
        case .display:
            headed(category) { SettingsDisplayPane() }
        case .localMCP:
            headed(category) { SettingsLocalMCPPane(pluginRuntime: pluginRuntime) }
        case .updates:
            headed(category) { SettingsUpdatesSection(updateManager: updateManager) }
        }
    }

    /// Stage-less pane: heading at the 12pt top gutter, then scrolling grouped cards.
    private func headed<Content: View>(_ category: SettingsCategory, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            SettingsPaneHeading(title: category.rawValue, description: category.summary)
                .padding(.bottom, 12)
            ScrollView(.vertical, showsIndicators: false) {
                content()
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .padding(.bottom, 16)
            }
        }
    }

    // MARK: - Rail

    private var rail: some View {
        VStack(spacing: 4) {
            ForEach(SettingsCategory.allCases) { category in
                railButton(category)
            }
            Spacer(minLength: 0)
            searchButton
        }
        .padding(.top, 44)
        .frame(width: 64)
        .frame(maxHeight: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Settings sections")
    }

    private func railButton(_ category: SettingsCategory) -> some View {
        let isSelected = selectedCategory == category
        let hasBadge = category == .updates && updateManager.availableVersion != nil
        return Button { select(category) } label: {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isSelected ? SettingsPalette.railActive : (hoveredCategory == category ? SettingsPalette.ink.opacity(0.04) : .clear))
                .frame(width: 36, height: 36)
                .overlay(
                    Image(systemName: category.icon)
                        .font(.system(size: 16, weight: .regular))
                        .foregroundStyle(isSelected ? SettingsPalette.ink : SettingsPalette.railInactive)
                )
                .overlay(alignment: .topTrailing) {
                    if hasBadge {
                        Circle().fill(SettingsPalette.ink).frame(width: 6, height: 6).padding(7)
                    }
                }
                .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.94))
        .focusEffectDisabled()
        .help(category.rawValue)
        .accessibilityLabel(hasBadge ? "\(category.rawValue), update available" : category.rawValue)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .animation(MagnetiteMotion.primitive, value: isSelected)
        .onHover { hovering in
            withAnimation(MagnetiteMotion.primitive) {
                hoveredCategory = hovering ? category : (hoveredCategory == category ? nil : hoveredCategory)
            }
        }
    }

    private var searchButton: some View {
        Button { searchOpen.toggle() } label: {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(searchOpen ? SettingsPalette.ink : SettingsPalette.railInactive)
                .frame(width: 36, height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.94))
        .focusEffectDisabled()
        .help("Search settings")
        .accessibilityLabel("Search settings")
        .keyboardShortcut("f", modifiers: .command)
        .popover(isPresented: $searchOpen, arrowEdge: .trailing) { searchPopover }
    }

    private var searchPopover: some View {
        VStack(alignment: .leading, spacing: 4) {
            TextField("Search settings", text: $searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .foregroundStyle(SettingsPalette.ink)
                .padding(.horizontal, 10)
                .frame(height: 28)
                .background(Capsule(style: .continuous).fill(SettingsPalette.segmentTrack))
                .onSubmit {
                    if let first = filteredCategories.first { select(first); searchOpen = false }
                }
            ForEach(filteredCategories) { category in
                Button {
                    select(category)
                    searchOpen = false
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: category.icon).frame(width: 18)
                        Text(category.rawValue)
                        Spacer()
                    }
                    .font(.system(size: 13))
                    .foregroundStyle(category == selectedCategory ? SettingsPalette.ink : SettingsPalette.muted)
                    .frame(height: 26)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .frame(width: 230)
        .preferredColorScheme(.dark)
    }

    // MARK: - Footer

    private var footer: some View {
        HStack(spacing: 16) {
            Text("notchthing \(updateManager.currentShortVersion)")
                .foregroundStyle(SettingsPalette.ink)
            Rectangle().fill(SettingsPalette.rule).frame(height: 0.5)
            Button { select(.updates) } label: {
                Text(updateManager.availableVersion.map { "update \($0) available" } ?? "up to date")
                    .foregroundStyle(updateManager.availableVersion == nil ? SettingsPalette.railInactive : SettingsPalette.ink)
            }
            .buttonStyle(.plain)
            .focusEffectDisabled()
            Text("\(activePluginCount) plugin\(activePluginCount == 1 ? "" : "s") active")
        }
        .font(.system(size: 11, design: .monospaced))
        .foregroundStyle(SettingsPalette.railInactive)
        .lineLimit(1)
        .padding(.horizontal, 16)
        .frame(height: 36)
    }
}
