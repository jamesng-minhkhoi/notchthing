import ServiceManagement
import SwiftUI

private enum SettingsCategory: String, CaseIterable, Identifiable {
    case appearance = "Appearance"
    case plugins = "Notch Apps"
    case behavior = "Behavior"
    case display = "Displays"
    case localMCP = "Advanced"

    var id: String { rawValue }

    var keywords: String {
        switch self {
        case .appearance: return "interface appearance notch pill style width height radius material oled glass outline equalizer idle"
        case .plugins: return "plugins registry store extensions permissions shortcuts apps"
        case .localMCP: return "mcp local api claude codex cursor bearer token port developer"
        case .behavior: return "behavior hover delay collapse swipe launch login spotlight mirror updates keyboard accessibility"
        case .display: return "display monitor cursor alignment fullscreen screen sharing"
        }
    }

    var icon: String {
        switch self {
        case .appearance: return "uiwindow.split.2x1"
        case .plugins: return "puzzlepiece.extension.fill"
        case .localMCP: return "sparkles"
        case .behavior: return "bolt.fill"
        case .display: return "display"
        }
    }

    var gradientColors: [Color] {
        switch self {
        case .appearance: return [Color(red: 64 / 255, green: 68 / 255, blue: 86 / 255), Color(red: 34 / 255, green: 36 / 255, blue: 48 / 255)]
        case .plugins: return [Color(red: 99 / 255, green: 102 / 255, blue: 241 / 255), Color(red: 79 / 255, green: 70 / 255, blue: 229 / 255)]
        case .localMCP: return [Color(red: 191 / 255, green: 90 / 255, blue: 242 / 255), Color(red: 147 / 255, green: 51 / 255, blue: 234 / 255)]
        case .behavior: return [Color(red: 251 / 255, green: 146 / 255, blue: 60 / 255), Color(red: 234 / 255, green: 88 / 255, blue: 12 / 255)]
        case .display: return [Color(red: 56 / 255, green: 189 / 255, blue: 248 / 255), Color(red: 37 / 255, green: 99 / 255, blue: 235 / 255)]
        }
    }
}

struct SettingsAndLicenseView: View {
    let licenseManager: LicenseManager
    let pluginRuntime: PluginRuntimeCoordinator
    let updateManager: UpdateManager

    @AppStorage("nmp.telemetryOptIn") private var telemetryOptIn = false
    @AppStorage("nmp.mirrorExternal") private var mirrorExternal = true
    @AppStorage("nmp.twoFingerSwipe") private var twoFingerSwipe = true
    @AppStorage("nmp.hoverToExpand") private var hoverToExpand = true
    @AppStorage("nmp.closeSpotlightOnOutsideClick") private var closeSpotlightOnOutsideClick = true
    @AppStorage(NotchSettingsKey.hoverDelayMs) private var hoverDelayMs = NotchSettingsDefaults.hoverDelayMs
    @AppStorage(NotchSettingsKey.collapseDelayMs) private var collapseDelayMs = NotchSettingsDefaults.collapseDelayMs
    @AppStorage(NotchSettingsKey.notchStyle) private var notchStyle = NotchSettingsDefaults.notchStyle
    @AppStorage(NotchSettingsKey.displayPlacement) private var displayPlacement = NotchSettingsDefaults.displayPlacement
    @AppStorage(NotchSettingsKey.pillAlignment) private var pillAlignment = NotchSettingsDefaults.pillAlignment
    @AppStorage(NotchSettingsKey.hideInFullScreen) private var hideInFullScreen = NotchSettingsDefaults.hideInFullScreen
    @AppStorage(NotchSettingsKey.hideInScreenShare) private var hideInScreenShare = NotchSettingsDefaults.hideInScreenShare

    @State private var selectedCategory: SettingsCategory = .appearance
    @State private var hoveredCategory: SettingsCategory?
    @State private var history: [SettingsCategory] = [.appearance]
    @State private var historyIndex = 0
    @State private var searchText = ""
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var axTrusted = GlobalShortcutManager.isAccessibilityTrusted
    @Namespace private var sidebarNS

    private var paneTransition: AnyTransition {
        guard !MagnetiteMotion.reduceMotion else { return .opacity }
        return .modifier(active: BlurDissolveModifier(opacity: 0, blur: 4, scale: 0.985), identity: BlurDissolveModifier(opacity: 1, blur: 0, scale: 1.0))
    }

    private var titleSwapTransition: AnyTransition {
        guard !MagnetiteMotion.reduceMotion else { return .opacity }
        return .modifier(active: BlurDissolveModifier(opacity: 0, blur: 3, scale: 0.96), identity: BlurDissolveModifier(opacity: 1, blur: 0, scale: 1.0))
    }

    private var filteredCategories: [SettingsCategory] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return SettingsCategory.allCases }
        return SettingsCategory.allCases.filter { $0.keywords.contains(q) }
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            detailPane
        }
        .frame(width: 760, height: 600)
        .background(Color(red: 13 / 255, green: 13 / 255, blue: 18 / 255))
        .ignoresSafeArea(.container, edges: .top)
        .preferredColorScheme(.dark)
        .focusEffectDisabled()
        .onAppear {
            launchAtLogin = SMAppService.mainApp.status == .enabled
            axTrusted = GlobalShortcutManager.isAccessibilityTrusted
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            axTrusted = GlobalShortcutManager.isAccessibilityTrusted
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("nt.selectPluginsTab"))) { _ in
            navigate(to: .plugins)
        }
        .onChange(of: searchText) { _, _ in
            if let first = filteredCategories.first, !filteredCategories.contains(selectedCategory) {
                navigate(to: first)
            }
        }
    }

    private func navigate(to category: SettingsCategory) {
        guard category != selectedCategory else { return }
        if historyIndex < history.count - 1 {
            history.removeSubrange((historyIndex + 1)...)
        }
        history.append(category)
        historyIndex = history.count - 1
        withAnimation(MagnetiteMotion.subviewSlide) { selectedCategory = category }
    }

    private func stepHistory(_ delta: Int) {
        let next = historyIndex + delta
        guard history.indices.contains(next) else { return }
        historyIndex = next
        withAnimation(MagnetiteMotion.subviewSlide) { selectedCategory = history[next] }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(MagnetiteColor.textSecondary)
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
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6.5)
            .background(Capsule(style: .continuous).fill(Color.white.opacity(0.065)))

            HStack(spacing: 10) {
                Circle()
                    .fill(LinearGradient(
                        colors: [Color(red: 99 / 255, green: 102 / 255, blue: 241 / 255), Color(red: 236 / 255, green: 72 / 255, blue: 153 / 255)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .overlay(
                        Image(systemName: "waveform")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                    )
                    .frame(width: 28, height: 28)

                VStack(alignment: .leading, spacing: 1) {
                    Text("NotchThing")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(MagnetiteColor.textPrimary)
                    let activePlugins = pluginRuntime.host.manifests.count + (pluginRuntime.musicEnabled ? 1 : 0)
                    Text("Running · \(activePlugins) plugins")
                        .font(.system(size: 10.5))
                        .foregroundStyle(MagnetiteColor.textSecondary)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)

            VStack(alignment: .leading, spacing: 2) {
                ForEach(filteredCategories) { category in
                    sidebarItem(category)
                    if category == .display && searchText.isEmpty {
                        Spacer().frame(height: 10)
                    }
                }
            }

            Spacer()
        }
        .padding(.top, 44)
        .padding(.horizontal, 10)
        .padding(.bottom, 14)
        .frame(width: 208)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(red: 17 / 255, green: 17 / 255, blue: 23 / 255))
        .overlay(alignment: .trailing) {
            Rectangle().fill(Color.white.opacity(0.07)).frame(width: 0.75)
        }
    }

    private func sidebarItem(_ category: SettingsCategory) -> some View {
        let isSelected = selectedCategory == category
        let isHovered = hoveredCategory == category
        return Button { navigate(to: category) } label: {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(LinearGradient(colors: category.gradientColors, startPoint: .top, endPoint: .bottom))
                    .overlay(
                        Image(systemName: category.icon)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.5)
                    )
                    .frame(width: 22, height: 22)
                Text(category.rawValue)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.white.opacity(0.10))
                        .matchedGeometryEffect(id: "settingsSidebarPill", in: sidebarNS)
                } else if isHovered {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.white.opacity(0.045))
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.985))
        .focusEffectDisabled()
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.14)) {
                hoveredCategory = hovering ? category : (hoveredCategory == category ? nil : hoveredCategory)
            }
        }
    }

    private var detailPane: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                HStack(spacing: 0) {
                    Button { stepHistory(-1) } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(historyIndex > 0 ? MagnetiteColor.textPrimary : MagnetiteColor.textMuted)
                            .frame(width: 28, height: 26)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(historyIndex == 0)
                    .focusEffectDisabled()

                    Rectangle().fill(Color.white.opacity(0.08)).frame(width: 0.75, height: 14)

                    Button { stepHistory(1) } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(historyIndex < history.count - 1 ? MagnetiteColor.textPrimary : MagnetiteColor.textMuted)
                            .frame(width: 28, height: 26)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(historyIndex >= history.count - 1)
                    .focusEffectDisabled()
                }
                .background(Capsule(style: .continuous).fill(Color.white.opacity(0.06)))
                .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75))

                Text(selectedCategory.rawValue)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(MagnetiteColor.textPrimary)
                    .id(selectedCategory)
                    .transition(titleSwapTransition)

                Spacer()

                if selectedCategory == .appearance {
                    SoftPillButton(title: "Reset") {
                        NotchSettingsDefaults.resetAppearance()
                    }
                    .focusEffectDisabled()
                    .transition(.opacity)
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 16)
            .padding(.bottom, 12)
            .overlay(alignment: .bottom) { Rectangle().fill(Color.white.opacity(0.06)).frame(height: 0.5) }

            ScrollView(.vertical, showsIndicators: true) {
                ZStack(alignment: .topLeading) {
                    switch selectedCategory {
                    case .appearance: SettingsAppearancePane().transition(paneTransition)
                    case .plugins: SettingsPluginsPane(pluginRuntime: pluginRuntime).transition(paneTransition)
                    case .localMCP: SettingsLocalMCPPane(pluginRuntime: pluginRuntime).transition(paneTransition)
                    case .behavior: behaviorPane.transition(paneTransition)
                    case .display: displayPane.transition(paneTransition)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(.horizontal, 22)
                .padding(.top, 14)
                .padding(.bottom, 22)
            }
            .clipped()
        }
    }

    private var behaviorPane: some View {
        VStack(alignment: .leading, spacing: 20) {
            SettingsSection(title: "Interaction") {
                SettingsGroupBox {
                    SettingsRow(title: "Expand on hover", subtitle: "Off requires clicking or pressing ⌥N") {
                        Toggle("", isOn: $hoverToExpand).labelsHidden().toggleStyle(.switch).focusEffectDisabled()
                    }
                    SettingsSliderRow(title: "Hover delay", value: $hoverDelayMs, range: 80...600, step: 20, unit: "ms")
                        .disabled(!hoverToExpand)
                        .opacity(hoverToExpand ? 1 : 0.42)
                    SettingsSliderRow(title: "Collapse grace", value: $collapseDelayMs, range: 120...800, step: 20, unit: "ms")
                        .disabled(!hoverToExpand)
                        .opacity(hoverToExpand ? 1 : 0.42)
                    SettingsRow(
                        title: "HUD keyboard & Accessibility",
                        subtitle: axTrusted
                            ? "⌥N, Space, Enter (Direct Paste), ←/→ & ⌘⌫ active"
                            : "Grant Accessibility for global ⌥N and Direct Paste (Enter)"
                    ) {
                        if axTrusted {
                            Text("Trusted")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(MagnetiteColor.equalizerGreen)
                        } else {
                            SoftPillButton(title: "Enable…") {
                                GlobalShortcutManager.requestAccessibilityPermission()
                            }
                            .focusEffectDisabled()
                        }
                    }
                    SettingsRow(title: "Two-finger swipe to skip", isLast: true) {
                        Toggle("", isOn: $twoFingerSwipe).labelsHidden().toggleStyle(.switch).focusEffectDisabled()
                    }
                }
            }

            SettingsSection(title: "System") {
                SettingsGroupBox {
                    SettingsRow(title: "Launch at login") {
                        Toggle("", isOn: $launchAtLogin)
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .focusEffectDisabled()
                            .onChange(of: launchAtLogin) { _, enabled in
                                if enabled { try? SMAppService.mainApp.register() } else { try? SMAppService.mainApp.unregister() }
                            }
                    }
                    SettingsRow(title: "Close Spotlight on outside click") {
                        Toggle("", isOn: $closeSpotlightOnOutsideClick).labelsHidden().toggleStyle(.switch).focusEffectDisabled()
                    }
                    SettingsRow(title: "Mirror system Now Playing") {
                        Toggle("", isOn: $mirrorExternal).labelsHidden().toggleStyle(.switch).focusEffectDisabled()
                    }
                    SettingsRow(title: "Anonymous diagnostics", isLast: true) {
                        Toggle("", isOn: $telemetryOptIn).labelsHidden().toggleStyle(.switch).focusEffectDisabled()
                    }
                }
            }

            SettingsUpdatesSection(updateManager: updateManager)
        }
    }

    private var displayPane: some View {
        SettingsSection(
            title: "Monitor & Placement",
            footnote: "Pill alignment applies when using Floating Pill style."
        ) {
            SettingsGroupBox {
                SettingsMenuRow(
                    title: "Active display",
                    selection: $displayPlacement,
                    options: [("primary", "Primary"), ("cursor", "Follow cursor"), ("builtin", "Built-in")]
                )
                SettingsRow(title: "Pill alignment", subtitle: notchStyle == "pill" ? nil : "Only applies when Floating Pill style is active") {
                    SettingsIconSegmentedControl(
                        selection: $pillAlignment,
                        options: [
                            ("left", "Left", "sidebar.left"),
                            ("center", "Center", "rectangle.center.inset.filled"),
                            ("right", "Right", "sidebar.right")
                        ]
                    )
                    .disabled(notchStyle != "pill")
                    .opacity(notchStyle == "pill" ? 1 : 0.42)
                }
                SettingsRow(title: "Hide in full-screen") {
                    Toggle("", isOn: $hideInFullScreen).labelsHidden().toggleStyle(.switch).focusEffectDisabled()
                }
                SettingsRow(
                    title: "Hide during screen sharing",
                    subtitle: "Keeps the notch private on Zoom, Meet, and recordings",
                    isLast: true
                ) {
                    Toggle("", isOn: $hideInScreenShare).labelsHidden().toggleStyle(.switch).focusEffectDisabled()
                }
            }
        }
        .onChange(of: displayPlacement) { _, _ in NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil) }
        .onChange(of: pillAlignment) { _, _ in NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil) }
        .onChange(of: hideInFullScreen) { _, _ in NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil) }
        .onChange(of: hideInScreenShare) { _, _ in NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil) }
    }
}
