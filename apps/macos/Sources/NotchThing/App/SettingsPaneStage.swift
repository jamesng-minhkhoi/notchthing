import SwiftUI

/// The Settings window's right column. The wallpaper and the one notch stay put; the notch
/// morphs its size and only what sits under it dissolves. Panes with nothing to preview show
/// what their settings produce.
struct SettingsPaneStage: View {
    let category: SettingsCategory
    let pluginRuntime: PluginRuntimeCoordinator
    let updateManager: UpdateManager
    let styles: StyleStore
    @Binding var pinDrag: PinDragState
    @State private var appearanceExpanded = false

    var body: some View {
        SettingsStagePanel {
            ZStack(alignment: .top) {
                content
                    .id(category)
                    .transition(MagnetiteMotion.silkContentTransition)
                SettingsStageNotch(category: category, host: pluginRuntime.host, drag: $pinDrag, appearanceExpanded: appearanceExpanded, styles: styles)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder private var content: some View {
        switch category {
        case .appearance: SettingsAppearanceStage(previewExpanded: $appearanceExpanded, styles: styles)
        case .plugins: SettingsPinStage(host: pluginRuntime.host, drag: $pinDrag)
        case .behavior: SettingsBehaviorStage()
        case .display: SettingsDisplayStage()
        case .localMCP: SettingsMCPStage(pluginRuntime: pluginRuntime)
        case .updates: SettingsUpdatesStage(updateManager: updateManager)
        }
    }
}

/// Mono caption on a dark capsule, pinned to the stage's bottom edge.
struct SettingsStageChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 11, design: .monospaced))
            .foregroundStyle(SettingsPalette.ink)
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(.black.opacity(0.72)))
    }
}

private struct StageLayout<Center: View>: View {
    let chip: String
    @ViewBuilder let center: () -> Center

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: SettingsStageNotch.wingsSize.height) // under the stage's notch
            Spacer(minLength: 12)
            center()
            Spacer(minLength: 12)
            SettingsStageChip(text: chip).padding(.bottom, 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

struct SettingsBehaviorStage: View {
    @AppStorage("nmp.hoverToExpand") private var hoverToExpand = true
    @AppStorage(NotchSettingsKey.hoverDelayMs) private var hoverDelayMs = NotchSettingsDefaults.hoverDelayMs

    var body: some View {
        StageLayout(chip: hoverToExpand ? "Opens after \(Int(hoverDelayMs)) ms of hover" : "Opens on click or ⌥N") {
            Image(systemName: hoverToExpand ? "cursorarrow.motionlines" : "cursorarrow.click")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(Color.white.opacity(0.9))
                .contentTransition(.symbolEffect(.replace))
        }
        .animation(MagnetiteMotion.snap, value: hoverToExpand)
    }
}

struct SettingsDisplayStage: View {
    @AppStorage(NotchSettingsKey.displayPlacement) private var displayPlacement = NotchSettingsDefaults.displayPlacement

    private var placement: (symbol: String, chip: String) {
        switch displayPlacement {
        case "cursor": return ("cursorarrow.rays", "Follows the display your cursor is on")
        case "builtin": return ("laptopcomputer", "Stays on the built-in display")
        default: return ("display", "Stays on the primary display")
        }
    }

    var body: some View {
        StageLayout(chip: placement.chip) {
            Image(systemName: placement.symbol)
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(Color.white.opacity(0.9))
                .contentTransition(.symbolEffect(.replace))
        }
        .animation(MagnetiteMotion.snap, value: displayPlacement)
    }
}

/// The config an MCP client receives, token masked; Copy config in the column copies the real one.
struct SettingsMCPStage: View {
    let pluginRuntime: PluginRuntimeCoordinator

    var body: some View {
        VStack(spacing: 0) {
            ViewThatFits(in: .horizontal) {
                json(size: 11)
                json(size: 9.5)
                json(size: 8.5)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.black.opacity(0.42)))
            .padding(.horizontal, 20)
            .padding(.top, 56)
            .opacity(pluginRuntime.mcpEnabled ? 1 : 0.45)
            Spacer(minLength: 12)
            SettingsStageChip(text: pluginRuntime.mcpEnabled ? "Copy config pastes the real token" : "Server is off")
                .padding(.bottom, 16)
        }
        .animation(MagnetiteMotion.snap, value: pluginRuntime.mcpEnabled)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pluginRuntime.mcpEnabled ? "MCP client config, token hidden" : "MCP server is off")
    }

    private func json(size: CGFloat) -> some View {
        Text(SettingsLocalMCPPane.config(port: pluginRuntime.mcpServer.port, token: SettingsLocalMCPPane.masked(pluginRuntime.mcpServer.bearerToken)))
            .font(.system(size: size, design: .monospaced))
            .foregroundStyle(SettingsPalette.ink)
            .lineSpacing(2)
            .fixedSize()
    }
}

struct SettingsUpdatesStage: View {
    let updateManager: UpdateManager
    @AppStorage(AppIconManager.defaultsKey) private var iconChoice = AppIconChoice.paper.rawValue

    var body: some View {
        StageLayout(chip: SettingsSidebar.statusLine(updateManager)) {
            VStack(spacing: 12) {
                Image(nsImage: AppIconManager.logo)
                    .resizable().interpolation(.high)
                    .frame(width: 96, height: 96)
                    .shadow(color: .black.opacity(0.35), radius: 18, y: 10)
                    .id(iconChoice)
                    .accessibilityHidden(true)
                Text("NotchThing \(updateManager.currentShortVersion)")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color.white)
            }
        }
    }
}
