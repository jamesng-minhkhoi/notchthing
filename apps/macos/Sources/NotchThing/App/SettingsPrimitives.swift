import SwiftUI

/// Settings-window palette (C2 v3). Warm paper neutrals with a single accent detail tint.
/// Scoped to the Settings window only — the notch itself stays pure `#000`.
enum SettingsPalette {
    static let paper = Color(red: 16 / 255, green: 18 / 255, blue: 15 / 255)
    static let card = Color(red: 26 / 255, green: 27 / 255, blue: 24 / 255)
    static let tile = Color(red: 42 / 255, green: 43 / 255, blue: 39 / 255)
    static let ink = Color(red: 236 / 255, green: 236 / 255, blue: 234 / 255)
    static let inkSoft = ink.opacity(0.55)
    static let muted = Color(red: 156 / 255, green: 159 / 255, blue: 151 / 255)
    static let railInactive = Color(red: 138 / 255, green: 141 / 255, blue: 133 / 255)
    static let wingEmpty = Color(red: 110 / 255, green: 113 / 255, blue: 106 / 255)
    static let rule = ink.opacity(0.09)
    static let rim = ink.opacity(0.16)
    static let railActive = ink.opacity(0.08)
    static let controlTrack = ink.opacity(0.14)
    static let segmentTrack = ink.opacity(0.06)
    static let pillFill = Color(red: 245 / 255, green: 245 / 255, blue: 244 / 255)
    static let accent = Color(red: 242 / 255, green: 113 / 255, blue: 28 / 255)
    static let accentSoft = accent.opacity(0.2)
    static let error = Color(red: 248 / 255, green: 113 / 255, blue: 113 / 255)

    // Legacy aliases still referenced by sheets.
    static let divider = rule
}

/// Stable per-plugin tint (used by onboarding and preference sheets). Hash-based, never keyed on plugin ids.
enum PluginAccent {
    static func color(for id: String, token: NotchColorToken? = nil) -> Color {
        if let token { return NotchAuraStyle.color(for: token) }
        let palette: [Color] = [
            Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255),
            Color(red: 1.0, green: 159 / 255, blue: 10 / 255),
            Color(red: 191 / 255, green: 90 / 255, blue: 242 / 255),
            Color(red: 90 / 255, green: 200 / 255, blue: 250 / 255),
            Color(red: 255 / 255, green: 214 / 255, blue: 10 / 255),
            Color(red: 129 / 255, green: 140 / 255, blue: 248 / 255)
        ]
        let sum = id.unicodeScalars.reduce(0) { ($0 &* 31) &+ Int($1.value) }
        return palette[abs(sum) % palette.count]
    }
}

struct MagnetiteTabButtonStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.985

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !MagnetiteMotion.reduceMotion ? pressedScale : 1.0)
            .animation(MagnetiteMotion.primitive, value: configuration.isPressed)
    }
}

/// Small sentence-case group label aligned to the 16pt text inset.
struct SettingsSection<Content: View>: View {
    let title: String
    var trailingText: String?
    var footnote: String?
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(SettingsPalette.muted)
                Spacer()
                if let trailingText {
                    Text(trailingText)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(SettingsPalette.muted)
                }
            }
            .padding(.horizontal, 16)

            content()

            if let footnote {
                Text(footnote)
                    .font(.system(size: 11))
                    .foregroundStyle(SettingsPalette.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 16)
                    .padding(.top, 2)
            }
        }
    }
}

/// Grouped list card: `#1A1B18`, radius 12, no border.
struct SettingsGroupBox<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            content()
        }
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(SettingsPalette.card))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// List row (min 48pt): 13pt medium name, 12pt muted description beneath it (wraps to two lines).
struct SettingsRow<Control: View>: View {
    let title: String
    var subtitle: String?
    var isLast: Bool = false
    @ViewBuilder let control: () -> Control

    var body: some View {
        HStack(spacing: 16) {
            SettingsRowText(title: title, subtitle: subtitle)
            Spacer(minLength: 8)
            control().fixedSize()
        }
        .padding(.vertical, 9)
        .frame(minHeight: 48)
        .padding(.horizontal, 16)
        .overlay(alignment: .bottom) {
            if !isLast { SettingsRule().padding(.leading, 16) }
        }
        .accessibilityElement(children: .contain)
    }
}

/// Row title with its description on the line below (two lines max; full text in the tooltip).
struct SettingsRowText: View {
    let title: String
    var subtitle: String?
    var badge: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(SettingsPalette.ink)
                if let badge {
                    Text(badge)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(SettingsPalette.muted)
                }
            }
            .lineLimit(1)
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(SettingsPalette.muted)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .help(subtitle)
            }
        }
    }
}

struct SettingsRule: View {
    var body: some View {
        Rectangle().fill(SettingsPalette.rule).frame(height: 0.5)
    }
}

/// Text + `chevron.up.chevron.down` menu label used by placement and option menus.
struct SettingsMenuLabel: View {
    let text: String
    var color: Color = SettingsPalette.ink

    var body: some View {
        HStack(spacing: 3) {
            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(color)
                .lineLimit(1)
            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 11 * 0.8, weight: .medium))
                .foregroundStyle(SettingsPalette.muted)
        }
        .contentShape(Rectangle())
    }
}

struct SettingsMenuRow: View {
    let title: String
    var subtitle: String?
    @Binding var selection: String
    let options: [(String, String)]
    var isLast: Bool = false

    private var currentLabel: String {
        options.first(where: { $0.0 == selection })?.1 ?? selection
    }

    var body: some View {
        SettingsRow(title: title, subtitle: subtitle, isLast: isLast) {
            Menu {
                ForEach(options, id: \.0) { value, label in
                    Button {
                        withAnimation(MagnetiteMotion.primitive) { selection = value }
                    } label: {
                        if selection == value {
                            Label(label, systemImage: "checkmark")
                        } else {
                            Text(label)
                        }
                    }
                }
            } label: {
                SettingsMenuLabel(text: currentLabel)
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .fixedSize()
            .focusEffectDisabled()
            .accessibilityLabel(title)
            .accessibilityValue(currentLabel)
        }
    }
}

struct SettingsSliderRow: View {
    let title: String
    var isLast: Bool = false
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let unit: String
    var defaultValue: Double?
    var subtitle: String?

    var body: some View {
        SettingsRow(title: title, subtitle: subtitle, isLast: isLast) {
            HStack(spacing: 10) {
                SettingsSlider(title: title, value: $value, range: range, step: step, defaultValue: defaultValue)
                    .frame(width: 148)
                Text("\(Int(value)) \(unit)")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(SettingsPalette.muted)
                    .contentTransition(.numericText(value: value))
                    .animation(MagnetiteMotion.snap, value: value)
                    .frame(width: 52, alignment: .trailing)
            }
        }
    }
}

/// Picker card used in Appearance / Displays: tile thumbnail, ink ring when selected.
struct SettingsVisualCard<Thumbnail: View>: View {
    let label: String
    let isSelected: Bool
    /// Five to a row instead of three.
    var isCompact = false
    let action: () -> Void
    @ViewBuilder let thumbnail: () -> Thumbnail
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous).fill(SettingsPalette.paper)
                    thumbnail()
                }
                .frame(height: 46)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text(label)
                    .font(.system(size: isCompact ? 11 : 12, weight: .medium))
                    .foregroundStyle(isSelected ? SettingsPalette.ink : SettingsPalette.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(isCompact ? 0.82 : 1)
            }
            .padding(isCompact ? 5 : 8)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? SettingsPalette.tile : (isHovered ? SettingsPalette.tile.opacity(0.6) : Color.clear))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(isSelected ? SettingsPalette.ink : SettingsPalette.rule, lineWidth: isSelected ? 1.5 : 0.5)
            )
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.975))
        .focusEffectDisabled()
        .accessibilityLabel(label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .onHover { hovering in
            withAnimation(MagnetiteMotion.primitive) { isHovered = hovering }
        }
    }
}
