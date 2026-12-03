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
    static let eqStyle = "nmp.eqStyle"                     // "mono" | "tinted" | "off"
    static let idleMode = "nmp.idleMode"                   // "show" | "dim" | "hide"
    static let hoverDelayMs = "nmp.hoverDelayMs"           // Double: 80...600 (default 300)
    static let collapseDelayMs = "nmp.collapseDelayMs"     // Double: 120...800 (default 280)
    static let displayPlacement = "nmp.displayPlacement"   // "primary" | "cursor" | "builtin"
    static let pillAlignment = "nmp.pillAlignment"         // "left" | "center" | "right"
    static let hideInFullScreen = "nmp.hideInFullScreen"   // Bool (default true)
    static let hideInScreenShare = "nmp.hideInScreenShare" // Bool (default true)
    static let hudGlowStyle = "nmp.hudGlowStyle"           // "halo" | "obsidian" | "glass" | "stealth"
    static let hudLayoutMode = "nmp.hudLayoutMode"         // "adaptive" | "single" | "bento"
    static let statusSignalStyle = "nmp.statusSignalStyle" // "calm" | "alive" | "mono"
    static let auraColorOverride = "nmp.auraColorOverride" // "auto" | "blue" | "purple" | "amber" | "green"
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
    static let eqStyle = "mono"
    static let idleMode = "show"
    static let hoverDelayMs: Double = 300
    static let collapseDelayMs: Double = 280
    static let displayPlacement = "primary"
    static let pillAlignment = "center"
    static let hideInFullScreen = true
    static let hideInScreenShare = false
    static let hudGlowStyle = "obsidian"
    static let hudLayoutMode = "studio"
    static let statusSignalStyle = "calm"
    static let auraColorOverride = "auto"

    static func double(forKey key: String, fallback: Double, defaults: UserDefaults = .standard) -> Double {
        defaults.object(forKey: key) as? Double ?? fallback
    }

    static func string(forKey key: String, fallback: String, defaults: UserDefaults = .standard) -> String {
        defaults.string(forKey: key) ?? fallback
    }

    static func bool(forKey key: String, fallback: Bool, defaults: UserDefaults = .standard) -> Bool {
        defaults.object(forKey: key) as? Bool ?? fallback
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
        defaults.set(eqStyle, forKey: NotchSettingsKey.eqStyle)
        defaults.set(idleMode, forKey: NotchSettingsKey.idleMode)
        defaults.set(hudGlowStyle, forKey: NotchSettingsKey.hudGlowStyle)
        defaults.set(hudLayoutMode, forKey: NotchSettingsKey.hudLayoutMode)
        defaults.set(statusSignalStyle, forKey: NotchSettingsKey.statusSignalStyle)
        defaults.set(auraColorOverride, forKey: NotchSettingsKey.auraColorOverride)
        NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil)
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
