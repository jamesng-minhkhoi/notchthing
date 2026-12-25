import AppKit
import SwiftUI

extension Notification.Name {
    static let notchLayoutSettingsChanged = Notification.Name("nmp.layoutSettingsChanged")
}

enum NotchSettingsKey {
    static let notchStyle = "nmp.notchStyle"               // "auto" | "notch" | "pill"
    static let collapsedWidth = "nmp.collapsedWidth"       // Double: 150...270 (default 192)
    static let collapsedHeight = "nmp.collapsedHeight"     // Double: 24...38 (default 30)
    static let cornerRadius = "nmp.cornerRadius"           // Double: 8...22 (default 12)
    static let pillTopOffset = "nmp.pillTopOffset"         // Double: 2...14 (default 6)
    static let expandedWidth = "nmp.expandedWidth"         // Double: 370 | 410 | 450 (default 410)
    static let surfaceMaterial = "nmp.surfaceMaterial"     // "oled" | "glass" | "frosted"
    static let rimStyle = "nmp.rimStyle"                   // "none" | "subtle" | "crisp"
    static let idleMode = "nmp.idleMode"                   // "show" | "dim" | "hide"
    static let hoverDelayMs = "nmp.hoverDelayMs"           // Double: 80...600 (default 300)
    static let collapseDelayMs = "nmp.collapseDelayMs"     // Double: 120...800 (default 280)
    static let displayPlacement = "nmp.displayPlacement"   // "primary" | "cursor" | "builtin"
    static let pillAlignment = "nmp.pillAlignment"         // "left" | "center" | "right"
    static let horizontalOffset = "nmp.horizontalOffset"   // Double: -360...360 (default 0)
    static let hoverZone = "nmp.hoverZone"                 // "full" | "compact" | "topEdge"
    static let hideInFullScreen = "nmp.hideInFullScreen"   // Bool (default true)
    static let hideInScreenShare = "nmp.hideInScreenShare" // Bool (default true)
    static let hudLayoutMode = "nmp.hudLayoutMode"         // "adaptive" | "single" | "bento"
    static let statusSignalStyle = "nmp.statusSignalStyle" // "calm" | "alive" | "mono"
}

enum NotchSettingsDefaults {
    static let notchStyle = "auto"
    static let collapsedWidth: Double = 192
    static let collapsedHeight: Double = 30
    static let cornerRadius: Double = 12
    static let pillTopOffset: Double = 6
    static let expandedWidth: Double = 410
    static let surfaceMaterial = "oled"
    static let rimStyle = "none"
    static let idleMode = "show"
    static let hoverDelayMs: Double = 300
    static let collapseDelayMs: Double = 280
    static let displayPlacement = "primary"
    static let pillAlignment = "center"
    static let horizontalOffset: Double = 0
    static let hoverZone = "compact"
    static let hideInFullScreen = true
    static let hideInScreenShare = false
    static let hudLayoutMode = "studio"
    static let statusSignalStyle = "calm"

    static func double(forKey key: String, fallback: Double, defaults: UserDefaults = .standard) -> Double {
        defaults.object(forKey: key) as? Double ?? fallback
    }

    static func string(forKey key: String, fallback: String, defaults: UserDefaults = .standard) -> String {
        defaults.string(forKey: key) ?? fallback
    }

    static func bool(forKey key: String, fallback: Bool, defaults: UserDefaults = .standard) -> Bool {
        defaults.object(forKey: key) as? Bool ?? fallback
    }

    /// Shell style and Glow accent are gone. Stealth Mono was Minimal Mono under another name, so it carries over.
    static func retireShellStyle(defaults: UserDefaults = .standard) {
        if defaults.string(forKey: "nmp.hudGlowStyle") == "stealth" {
            defaults.set("mono", forKey: NotchSettingsKey.statusSignalStyle)
        }
        defaults.removeObject(forKey: "nmp.hudGlowStyle")
        defaults.removeObject(forKey: "nmp.auraColorOverride")
    }

    static func resetAppearance(defaults: UserDefaults = .standard) {
        defaults.set(notchStyle, forKey: NotchSettingsKey.notchStyle)
        defaults.set(collapsedWidth, forKey: NotchSettingsKey.collapsedWidth)
        defaults.set(collapsedHeight, forKey: NotchSettingsKey.collapsedHeight)
        defaults.set(cornerRadius, forKey: NotchSettingsKey.cornerRadius)
        defaults.set(pillTopOffset, forKey: NotchSettingsKey.pillTopOffset)
        defaults.set(expandedWidth, forKey: NotchSettingsKey.expandedWidth)
        defaults.set(surfaceMaterial, forKey: NotchSettingsKey.surfaceMaterial)
        defaults.set(rimStyle, forKey: NotchSettingsKey.rimStyle)
        defaults.set(idleMode, forKey: NotchSettingsKey.idleMode)
        defaults.set(hudLayoutMode, forKey: NotchSettingsKey.hudLayoutMode)
        defaults.set(statusSignalStyle, forKey: NotchSettingsKey.statusSignalStyle)
        defaults.set(horizontalOffset, forKey: NotchSettingsKey.horizontalOffset)
        defaults.set(hoverZone, forKey: NotchSettingsKey.hoverZone)
        NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil)
    }

    static let tintedEqualizerColor = Color(red: 103 / 255, green: 183 / 255, blue: 209 / 255)

    static func equalizerTint(for style: String) -> Color {
        style == "tinted" ? tintedEqualizerColor : MagnetiteColor.equalizerGreen
    }

    static func rimColor(for style: String) -> Color {
        switch style {
        case "none": return .clear
        case "crisp": return Color.white.opacity(0.30)
        default: return MagnetiteColor.borderRim
        }
    }

    static func collapsedFill(for material: String, isPill: Bool) -> Color {
        let opaque = MagnetiteMotion.reduceTransparency
        switch material {
        case "glass":
            return Color(red: 12 / 255, green: 13 / 255, blue: 18 / 255).opacity(opaque ? 1.0 : 0.88)
        case "frosted":
            return Color(red: 30 / 255, green: 32 / 255, blue: 40 / 255).opacity(opaque ? 1.0 : 0.78)
        default:
            guard isPill else { return MagnetiteColor.notch }
            return opaque ? MagnetiteColor.pillOpaque : MagnetiteColor.pill
        }
    }
}

enum NotchHoverZone: String {
    case full
    case compact
    case topEdge
}

/// Shared layout & hover hit-zone geometry (DRY single source of truth for NotchPanelController & NotchHUDView).
enum NotchLayoutGeometry {
    static func useNotchStyle(notchStyle: String, hasHardwareNotch: Bool) -> Bool {
        switch notchStyle {
        case "notch": return true
        case "pill": return false
        default: return hasHardwareNotch
        }
    }

    static func desiredPanelWidth(layoutMode: String, expandedWidth: CGFloat) -> CGFloat {
        layoutMode == "studio" ? 800 : max(520, expandedWidth + 90)
    }

    static func panelX(
        screenFrame: CGRect,
        panelWidth: CGFloat,
        pillAlignment: String?,
        horizontalOffset: CGFloat
    ) -> CGFloat {
        guard let pillAlignment else { return screenFrame.midX - panelWidth / 2 }
        let baseX: CGFloat = switch pillAlignment {
        case "left": screenFrame.minX + 16
        case "right": screenFrame.maxX - panelWidth - 16
        default: screenFrame.midX - panelWidth / 2
        }
        let minX = screenFrame.minX + 12
        let maxX = max(minX, screenFrame.maxX - panelWidth - 12)
        return min(maxX, max(minX, baseX + horizontalOffset))
    }

    static func hoverZoneContains(
        point: CGPoint,
        bounds: CGSize,
        zone: NotchHoverZone,
        applyHorizontalInset: Bool
    ) -> Bool {
        guard bounds.width > 0, bounds.height > 0 else { return true }
        let limits: (maxY: CGFloat, insetRatio: CGFloat)
        switch zone {
        case .full: return true
        case .compact: limits = (max(10, bounds.height - 9), 0.16)
        case .topEdge: limits = (min(12, bounds.height * 0.45), 0.14)
        }
        guard point.y >= 0 && point.y <= limits.maxY else { return false }
        guard applyHorizontalInset else { return true }
        let insetX = bounds.width * limits.insetRatio
        return point.x >= insetX && point.x <= bounds.width - insetX
    }
}
