import AppKit
import SwiftUI

enum MagnetiteColor {
    static let notch = Color.black
    static let hudTop = Color(red: 5 / 255, green: 5 / 255, blue: 7 / 255).opacity(0.86)
    static let hudBottom = Color(red: 13 / 255, green: 14 / 255, blue: 18 / 255).opacity(0.80)
    static let spotlight = Color(red: 12 / 255, green: 12 / 255, blue: 16 / 255).opacity(0.82)
    static let pill = Color(red: 10 / 255, green: 10 / 255, blue: 13 / 255).opacity(0.82)
    static let hudTopOpaque = Color(red: 5 / 255, green: 5 / 255, blue: 7 / 255)
    static let hudBottomOpaque = Color(red: 13 / 255, green: 14 / 255, blue: 18 / 255)
    static let spotlightOpaque = Color(red: 12 / 255, green: 12 / 255, blue: 16 / 255)
    static let pillOpaque = Color(red: 10 / 255, green: 10 / 255, blue: 13 / 255)
    static let haloHover = Color.white.opacity(0.10)
    static let haloActive = Color.white.opacity(0.16)
    static let rowActive = Color.white.opacity(0.08)
    static let borderRim = Color.white.opacity(0.14)
    static let borderDivider = Color.white.opacity(0.08)

    static let textPrimary = Color(red: 237 / 255, green: 237 / 255, blue: 239 / 255) // #EDEDEF Silver Mist
    static let textSecondary = Color(red: 142 / 255, green: 142 / 255, blue: 147 / 255) // #8E8E93
    static let textMuted = Color(red: 82 / 255, green: 82 / 255, blue: 91 / 255) // #52525B

    static let success = Color(red: 52 / 255, green: 211 / 255, blue: 153 / 255)
    // Accents behind `NotchColorToken`; plugin content, aura and Settings swatches share these.
    static let accentBlue = Color(red: 10 / 255, green: 132 / 255, blue: 1.0)
    static let accentPurple = Color(red: 191 / 255, green: 90 / 255, blue: 242 / 255)
    static let accentAmber = Color(red: 1.0, green: 159 / 255, blue: 10 / 255)
    static let accentRed = Color(red: 1.0, green: 69 / 255, blue: 58 / 255)
    static let equalizerGreen = Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255) // #30D158 Apple System Green
    static let warning = Color(red: 251 / 255, green: 191 / 255, blue: 36 / 255)
    static let error = Color(red: 248 / 255, green: 113 / 255, blue: 113 / 255)
}

enum MagnetiteFont {
    static let trackTitle = Font.system(size: 14.5, weight: .semibold)
    static let trackArtist = Font.system(size: 12.5, weight: .regular)
    static let spotlightInput = Font.system(size: 15, weight: .regular)
    static let rowTitle = Font.system(size: 13, weight: .medium)
    static let rowSub = Font.system(size: 11.5, weight: .regular)
    static let tab = Font.system(size: 12, weight: .medium)
    static let chip = Font.system(size: 11.5, weight: .medium)
    static let lyricsActive = Font.system(size: 13.5, weight: .semibold)
    static let lyricsInactive = Font.system(size: 12.5, weight: .regular)
    static let timestamp = Font.system(size: 10.5, weight: .regular).monospacedDigit()
    static let caption = Font.system(size: 10.5, weight: .regular)
}

enum MagnetiteSpace {
    static let s1: CGFloat = 4
    static let s2: CGFloat = 8
    static let s3: CGFloat = 12
    static let s4: CGFloat = 16
    static let s5: CGFloat = 20
    static let s6: CGFloat = 24
}

enum MagnetiteRadius {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 6
    static let md: CGFloat = 9
    static let notch: CGFloat = 12
    static let art: CGFloat = 13
    static let overlay: CGFloat = 16
    static let hud: CGFloat = 24
}

enum MagnetiteMotion {
    static var reduceMotion: Bool {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }
    static var reduceTransparency: Bool {
        NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency
    }

    /// Option C (macOS Sequoia Silk): frictionless 0.52s glide with zero bounce.
    static var sequoiaSilk: Animation {
        reduceMotion ? .easeOut(duration: 0.16) : .smooth(duration: 0.52, extraBounce: 0)
    }
    /// Crisp fast opt-in preset (`motion: "snappy"` in `@notchthing/sdk`).
    static var sequoiaSnappy: Animation {
        reduceMotion ? .easeOut(duration: 0.12) : .smooth(duration: 0.28, extraBounce: 0)
    }
    /// Resolves a plugin's optional `motion` preset (`"silk"` default, `"snappy"`, or `"none"`).
    static func resolve(preset: String?) -> Animation? {
        switch preset?.lowercased() {
        case "none": return nil
        case "snappy": return sequoiaSnappy
        default: return sequoiaSilk
        }
    }
    /// Option C2 content swap: pure opacity + subtle 2px glass blur dissolve.
    static var silkContentTransition: AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .modifier(
            active: BlurDissolveModifier(opacity: 0, blur: 2, scale: 1.0),
            identity: BlurDissolveModifier(opacity: 1, blur: 0, scale: 1.0)
        )
    }

    static var expand: Animation {
        reduceMotion ? .easeOut(duration: 0.15) : .smooth(duration: 0.48, extraBounce: 0)
    }
    static var collapse: Animation {
        reduceMotion ? .easeOut(duration: 0.14) : .smooth(duration: 0.44, extraBounce: 0)
    }
    static var morph: Animation {
        sequoiaSilk
    }
    static var subviewSlide: Animation {
        sequoiaSilk
    }
    static var snap: Animation {
        reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.24, dampingFraction: 0.68)
    }
    static var primitive: Animation {
        reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.24, dampingFraction: 0.92)
    }
    static var overlay: Animation {
        reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.30, dampingFraction: 0.78)
    }
}

struct BlurDissolveModifier: ViewModifier {
    let opacity: Double
    let blur: CGFloat
    let scale: CGFloat

    func body(content: Content) -> some View {
        content.opacity(opacity).blur(radius: blur).scaleEffect(scale)
    }
}

struct VisualEffectBackdrop: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .hudWindow
    var cornerRadius: CGFloat = 0

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = .behindWindow
        view.state = .active
        view.wantsLayer = true
        view.layer?.cornerRadius = cornerRadius
        view.layer?.masksToBounds = true
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.layer?.cornerRadius = cornerRadius
    }
}
