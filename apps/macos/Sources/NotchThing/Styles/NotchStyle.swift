import SwiftUI

/// Everything a card needs to draw itself in one style. Views ask for a role ("text", "wash", "gauge")
/// and never for a fixed color. `standard` answers with the exact values the app has always used.
struct NotchStyle: Equatable {
    let id: String
    let name: String
    let isStandard: Bool
    let finish: StyleSpec.Finish
    let ink: Color
    let sub: Color
    let faint: Color
    let accent: Color
    let warning: Color
    /// Glyph on a control filled with `ink`.
    let onInk: Color
    let shellAccent: Color
    let isLight: Bool
    let oneInk: Bool
    let segmented: Bool
    let monospaced: Bool
    let radius: CGFloat
    let photo: StyleImage?
    private(set) var base: Base?

    /// Measured colors behind a non-standard style.
    struct Base: Equatable {
        let card: StyleColor
        /// The hardest spot on the card to read on: the card itself, or the brightest part of a darkened photo.
        let worst: StyleColor
        let ink: StyleColor
        let sub: StyleColor
        let accent: StyleColor
        let tokens: [NotchColorToken: StyleColor]
        let veil: Double
    }

    static let standard = NotchStyle(
        id: "standard", name: "Standard", isStandard: true, finish: .plain,
        ink: MagnetiteColor.textPrimary, sub: MagnetiteColor.textSecondary, faint: MagnetiteColor.textMuted,
        accent: MagnetiteColor.equalizerGreen, warning: MagnetiteColor.warning, onInk: .black, shellAccent: .white,
        isLight: false, oneInk: false, segmented: false, monospaced: false, radius: 16, photo: nil
    )

    // MARK: - Roles

    func color(_ token: NotchColorToken) -> Color {
        if let base { return (base.tokens[token] ?? base.ink).color }
        return switch token {
        case .primary: Color(red: 0.93, green: 0.93, blue: 0.94)
        case .secondary: Color.white.opacity(0.72)
        case .muted: Color(red: 0.56, green: 0.56, blue: 0.58)
        case .green: MagnetiteColor.equalizerGreen
        case .amber: MagnetiteColor.accentAmber
        case .blue: MagnetiteColor.accentBlue
        case .purple: MagnetiteColor.accentPurple
        case .red: MagnetiteColor.accentRed
        }
    }

    /// Rings, bars and rulers follow the style's accent; red still means trouble.
    func gauge(_ token: NotchColorToken) -> Color {
        guard let base else { return color(token) }
        return token == .red ? color(.red) : base.accent.color
    }

    /// Text that is white at `opacity` in Standard. Never see-through in a style, so its contrast holds.
    func text(_ opacity: Double) -> Color {
        isStandard ? Color.white.opacity(opacity) : (opacity >= 0.6 ? ink : sub)
    }

    /// Fills and hairlines: white at `opacity` in Standard, the text color otherwise.
    func wash(_ opacity: Double) -> Color {
        isStandard ? Color.white.opacity(opacity) : ink.opacity(isLight ? opacity * 0.9 : opacity * 1.25)
    }

    /// The empty part of a gauge.
    func track(_ opacity: Double) -> Color {
        isStandard ? Color.white.opacity(opacity) : ink.opacity(isLight ? 0.14 : 0.22)
    }

    /// Glyph on a control filled with a token color.
    func onFill(_ token: NotchColorToken, standard: Color = Color(red: 5 / 255, green: 6 / 255, blue: 8 / 255)) -> Color {
        guard let base else { return standard }
        return Self.glyph(on: base.tokens[token] ?? base.ink).color
    }

    /// Glyph on a control filled with the accent.
    var onAccent: Color { base.map { Self.glyph(on: $0.accent).color } ?? .black }

    /// A brand color, nudged toward the text color until it can be seen on this card.
    func brand(_ color: StyleColor) -> Color {
        guard let base else { return color.color }
        return oneInk ? ink : color.readable(on: base.worst, toward: base.ink, ratio: 3).color
    }

    /// The equalizer in the closed notch, which always sits on black.
    var closedAccent: Color { isStandard ? MagnetiteColor.equalizerGreen : shellAccent }

    static func glyph(on fill: StyleColor) -> StyleColor {
        fill.contrast(with: .white) >= fill.contrast(with: .nearBlack) ? .white : .nearBlack
    }

    static func == (lhs: NotchStyle, rhs: NotchStyle) -> Bool {
        lhs.id == rhs.id && lhs.base == rhs.base && lhs.photo === rhs.photo && lhs.finish == rhs.finish
            && lhs.segmented == rhs.segmented && lhs.monospaced == rhs.monospaced && lhs.radius == rhs.radius
            && lhs.name == rhs.name && lhs.shellAccent == rhs.shellAccent
    }
}

extension NotchStyle {
    static let minimumTextContrast = 4.5
    static let photoShade = StyleColor(red: 6 / 255, green: 7 / 255, blue: 14 / 255)
    /// Photos are never left brighter than this, so text keeps one calm look across them.
    static let minimumVeil = 0.36

    /// Builds the drawable style. `photoPixels` bounds the decoded photo (small for gallery thumbnails).
    init(spec: StyleSpec, directory: URL? = nil, photoPixels: Int = 1600) {
        let source = spec.finish == .photo ? StylePhoto.load(spec: spec, directory: directory, maxPixels: photoPixels) : nil
        let isPhoto = source != nil
        let veil = isPhoto ? (spec.veil ?? StylePhoto.veil(forBrightest: source?.brightest ?? .white)) : 0
        let card = isPhoto ? StyleColor.nearBlack : spec.card
        let worst: StyleColor = switch spec.finish {
        case .photo: (source?.brightest ?? card).mixed(with: Self.photoShade, isPhoto ? veil : 0)
        case .brushed: card.mixed(with: .white, 0.03)
        case .plain, .dots: card
        }
        let ink = isPhoto ? .white : (spec.ink ?? Self.automaticInk(on: worst))
        let sub = (spec.sub ?? worst.mixed(with: ink, isPhoto ? 0.82 : 0.72)).readable(on: worst, toward: ink, ratio: Self.minimumTextContrast)
        let accent = spec.accent ?? ink
        let base = Base(card: card, worst: worst, ink: ink, sub: sub, accent: accent, tokens: Self.tokens(spec: spec, worst: worst, ink: ink, sub: sub), veil: veil)

        id = spec.id
        name = spec.name
        isStandard = false
        finish = isPhoto || spec.finish != .photo ? spec.finish : .plain
        self.ink = ink.color
        self.sub = sub.color
        faint = sub.color
        self.accent = accent.color
        warning = (base.tokens[.amber] ?? ink).color
        onInk = (isPhoto || card.contrast(with: ink) < Self.minimumTextContrast ? Self.glyph(on: ink) : card).color
        let onBlack = spec.shellAccent ?? accent
        shellAccent = onBlack.contrast(with: StyleColor(red: 0, green: 0, blue: 0)) >= 3 ? onBlack.color : MagnetiteColor.textPrimary
        isLight = ink.luminance < worst.luminance
        oneInk = spec.oneInk ?? false
        segmented = spec.gauges == .segments
        monospaced = spec.monospaced ?? false
        radius = CGFloat(min(24, max(0, spec.cornerRadius ?? 16)))
        photo = source.map { $0.darkened(by: veil) }
        self.base = base
    }

    /// Dark or light text, whichever reads better.
    static func automaticInk(on card: StyleColor) -> StyleColor {
        let dark = StyleColor(red: 23 / 255, green: 24 / 255, blue: 26 / 255)
        let best = card.contrast(with: dark) > card.contrast(with: .white) ? dark : .white
        // Mid-tone cards need true black: soft black and white both fall short there.
        return card.contrast(with: best) >= minimumTextContrast ? best : StyleColor(red: 0, green: 0, blue: 0)
    }

    private static let hues: [NotchColorToken: StyleColor] = [
        .green: StyleColor(red: 48 / 255, green: 209 / 255, blue: 88 / 255),
        .amber: StyleColor(red: 1, green: 159 / 255, blue: 10 / 255),
        .blue: StyleColor(red: 90 / 255, green: 170 / 255, blue: 1),
        .purple: StyleColor(red: 191 / 255, green: 90 / 255, blue: 242 / 255),
        .red: StyleColor(red: 1, green: 69 / 255, blue: 58 / 255)
    ]

    private static func tokens(spec: StyleSpec, worst: StyleColor, ink: StyleColor, sub: StyleColor) -> [NotchColorToken: StyleColor] {
        var result: [NotchColorToken: StyleColor] = [.primary: ink, .secondary: sub, .muted: sub]
        for (token, hue) in hues {
            let wanted = spec.oneInk == true ? ink : (spec.tokens?[token.rawValue] ?? hue)
            result[token] = wanted.readable(on: worst, toward: ink, ratio: minimumTextContrast)
        }
        return result
    }
}

private struct NotchStyleKey: EnvironmentKey {
    static let defaultValue = NotchStyle.standard
}

extension EnvironmentValues {
    var notchStyle: NotchStyle {
        get { self[NotchStyleKey.self] }
        set { self[NotchStyleKey.self] = newValue }
    }
}
