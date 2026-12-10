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
        let layoutMode = NotchSettingsDefaults.string(
            forKey: NotchSettingsKey.hudLayoutMode,
            fallback: NotchSettingsDefaults.hudLayoutMode
        )
        let effectiveId = pluginRuntime.effectiveTabId(layoutMode: layoutMode)
        let token = pluginRuntime.host.activeAccentColor(for: effectiveId)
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
