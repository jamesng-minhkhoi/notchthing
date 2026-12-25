import AppKit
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
        case .localMCP: return Edition.isAppStore ? "Local MCP server, and moving your things here." : "Local MCP server and plugin development."
        case .updates: return Edition.isAppStore ? "New versions come through the App Store." : "Signed, notarized releases, installed quietly."
        }
    }

    var keywords: String {
        switch self {
        case .appearance: return "interface appearance app icon logo dock finder notch pill style width height radius material oled glass border equalizer idle"
        case .plugins: return "plugins registry store extensions permissions shortcuts slots music habit pocket notes pin pinned collapsed"
        case .behavior: return "behavior hover delay collapse swipe launch login quick search spotlight mirror keyboard accessibility"
        case .display: return "display monitor cursor alignment fullscreen screen sharing privacy"
        case .localMCP: return "mcp local api claude codex cursor bearer token port developer hot reload import move library folder"
        case .updates: return "update updates version release changelog download install"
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

/// Settings window (onboarding split): labelled sidebar, controls column, and a live stage
/// that previews the pane being edited. The window resizes; the stage takes the extra width.
struct SettingsAndLicenseView: View {
    let pluginRuntime: PluginRuntimeCoordinator
    let updateManager: UpdateManager
    var styles = StyleStore.shared

    @State var selectedCategory: SettingsCategory = .appearance
    /// Pane asked for by another surface; read on appear (new window) or on `selectCategoryNote`.
    static var requestedCategory: SettingsCategory?
    static let selectCategoryNote = Notification.Name("nt.selectSettingsCategory")
    @State private var searchText = ""
    @State private var pinDrag = PinDragState()
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var axTrusted = GlobalShortcutManager.isAccessibilityTrusted

    static let defaultSize = CGSize(width: 1020, height: 660)
    static let minSize = CGSize(width: 940, height: 600)

    private var filteredCategories: [SettingsCategory] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return SettingsCategory.allCases }
        return SettingsCategory.allCases.filter {
            $0.keywords.contains(q) || $0.rawValue.lowercased().contains(q)
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            SettingsSidebar(
                selection: selectedCategory,
                categories: filteredCategories,
                searchText: $searchText,
                updateManager: updateManager,
                onSelect: select
            )
            ZStack(alignment: .top) {
                pane(selectedCategory)
                    .id(selectedCategory)
                    .transition(MagnetiteMotion.silkContentTransition)
            }
            .padding(.top, 44)
            .padding(.horizontal, 8)
            .frame(minWidth: 400, maxWidth: 560, maxHeight: .infinity, alignment: .top)
            SettingsPaneStage(category: selectedCategory, pluginRuntime: pluginRuntime, updateManager: updateManager, styles: styles, pinDrag: $pinDrag)
                .frame(minWidth: 300, maxWidth: .infinity, maxHeight: .infinity)
                .padding([.top, .bottom, .trailing], 12)
        }
        .frame(minWidth: Self.minSize.width, minHeight: Self.minSize.height)
        .background(SettingsPalette.paper)
        .ignoresSafeArea()
        .tint(SettingsPalette.ink)
        .preferredColorScheme(.dark)
        .focusEffectDisabled()
        .onAppear {
            launchAtLogin = SMAppService.mainApp.status == .enabled
            axTrusted = GlobalShortcutManager.isAccessibilityTrusted
            if pluginRuntime.pendingDeepLink != nil { selectedCategory = .plugins }
            if let requested = Self.requestedCategory { selectedCategory = requested; Self.requestedCategory = nil }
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
        .onReceive(NotificationCenter.default.publisher(for: Self.selectCategoryNote)) { _ in
            if let requested = Self.requestedCategory { select(requested); Self.requestedCategory = nil }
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
            SettingsAppearancePane(styles: styles)
        case .plugins:
            SettingsPluginsPane(pluginRuntime: pluginRuntime, pinDrag: pinDrag)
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

    /// Two-tone heading at the column top, then scrolling grouped cards.
    private func headed<Content: View>(_ category: SettingsCategory, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            SettingsPaneHeading(title: category.rawValue, description: category.summary)
                .padding(.bottom, 16)
            ScrollView(.vertical, showsIndicators: false) {
                content()
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .padding(.bottom, 20)
            }
        }
    }
}

extension SettingsAndLicenseView {
    /// The Settings window: resizable down to `minSize`, minimizable. The hosting view reports only
    /// its minimum, so the window (not SwiftUI's ideal size) owns the frame.
    static func makeWindow(_ view: SettingsAndLicenseView) -> NSWindow {
        let win = NSWindow(
            contentRect: NSRect(origin: .zero, size: defaultSize),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        win.title = "NotchThing Settings"
        win.titleVisibility = .hidden
        win.titlebarAppearsTransparent = true
        win.appearance = NSAppearance(named: .darkAqua)
        win.backgroundColor = NSColor(red: 16 / 255, green: 18 / 255, blue: 15 / 255, alpha: 1)
        win.isReleasedWhenClosed = false
        win.level = .floating
        let hosting = FirstClickHostingView(rootView: AnyView(view))
        hosting.safeAreaRegions = []
        hosting.sizingOptions = [.minSize]
        win.contentView = hosting
        win.contentMinSize = minSize
        return win
    }

    /// The autosaved frame also remembers a window once stretched or snapped to the screen's height, which then
    /// opened that tall forever. Full height is temporary: reopen at the default size. Any other size is kept.
    static func resetIfFullHeight(_ win: NSWindow) {
        guard let screen = win.screen ?? NSScreen.main,
              win.frame.height > defaultSize.height, win.frame.height >= screen.visibleFrame.height * 0.9 else { return }
        win.setFrame(NSRect(origin: win.frame.origin, size: defaultSize), display: false)
        win.center()
    }
}

/// Acts on the first click even while its window isn't key (the notch panel takes key on every
/// hover-open), instead of spending that click on re-focusing the window.
/// Non-generic on purpose: a generic NSHostingView subclass crashes the -O compiler (EarlyPerfInliner, deinit).
final class FirstClickHostingView: NSHostingView<AnyView> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
