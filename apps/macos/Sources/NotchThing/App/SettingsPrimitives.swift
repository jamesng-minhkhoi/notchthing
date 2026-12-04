import SwiftUI

enum SettingsPalette {
    static let windowBg = Color(red: 12 / 255, green: 12 / 255, blue: 16 / 255)
    static let sidebarBg = Color(red: 17 / 255, green: 17 / 255, blue: 22 / 255)
    static let cardBg = Color.white.opacity(0.036)
    static let cardBorder = Color.white.opacity(0.075)
    static let divider = Color.white.opacity(0.06)
    static let rowHover = Color.white.opacity(0.025)
    static let activeBlue = Color(red: 10 / 255, green: 132 / 255, blue: 1.0)
}

struct MagnetiteTabButtonStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.985

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !MagnetiteMotion.reduceMotion ? pressedScale : 1.0)
            .animation(MagnetiteMotion.primitive, value: configuration.isPressed)
    }
}

struct SettingsSection<Content: View>: View {
    let title: String
    var trailingText: String?
    var footnote: String?
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.55)
                    .foregroundStyle(MagnetiteColor.textMuted)
                Spacer()
                if let trailingText {
                    Text(trailingText)
                        .font(.system(size: 11))
                        .foregroundStyle(MagnetiteColor.textMuted)
                }
            }
            .padding(.horizontal, 2)

            content()

            if let footnote {
                Text(footnote)
                    .font(.system(size: 11))
                    .foregroundStyle(MagnetiteColor.textMuted)
                    .padding(.horizontal, 4)
                    .padding(.top, 2)
            }
        }
    }
}

struct SettingsGroupBox<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            content()
        }
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(SettingsPalette.cardBg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(SettingsPalette.cardBorder, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct SettingsRow<Control: View>: View {
    let title: String
    var subtitle: String?
    var isLast: Bool = false
    @ViewBuilder let control: () -> Control
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(MagnetiteColor.textPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(MagnetiteColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            control()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10.5)
        .background(isHovered ? SettingsPalette.rowHover : Color.clear)
        .overlay(alignment: .bottom) {
            if !isLast {
                Rectangle()
                    .fill(SettingsPalette.divider)
                    .frame(height: 0.75)
                    .padding(.leading, 14)
            }
        }
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.14)) { isHovered = hovering }
        }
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
                HStack(spacing: 6) {
                    Text(currentLabel)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(MagnetiteColor.textPrimary)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(MagnetiteColor.textSecondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(Color.white.opacity(0.1), lineWidth: 0.75))
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .focusEffectDisabled()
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
                Slider(value: $value, in: range, step: step)
                    .frame(width: 148)
                    .tint(Color.white.opacity(0.85))
                    .focusEffectDisabled()
                    .onTapGesture(count: 2) {
                        if let defaultValue {
                            withAnimation(MagnetiteMotion.snap) { value = defaultValue }
                        }
                    }
                Text("\(Int(value)) \(unit)")
                    .font(MagnetiteFont.timestamp)
                    .foregroundStyle(MagnetiteColor.textSecondary)
                    .contentTransition(.numericText(value: value))
                    .animation(MagnetiteMotion.snap, value: value)
                    .frame(width: 48, alignment: .trailing)
            }
        }
    }
}

/// Unified sliding-pill segmented control used across all Settings panes.
struct SettingsSegmentedControl<T: Hashable>: View {
    @Binding var selection: T
    let options: [(T, String)]
    var lightPill: Bool = false
    @Namespace private var segNS

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.0) { value, label in
                let isSelected = selection == value
                Button {
                    withAnimation(MagnetiteMotion.snap) { selection = value }
                } label: {
                    Text(label)
                        .font(.system(size: 11.5, weight: isSelected ? .semibold : .medium))
                        .foregroundStyle(
                            isSelected
                                ? (lightPill ? Color(red: 12 / 255, green: 12 / 255, blue: 16 / 255) : Color.white)
                                : MagnetiteColor.textSecondary
                        )
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4.5)
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(lightPill ? Color.white : Color.white.opacity(0.15))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .strokeBorder(lightPill ? Color.clear : Color.white.opacity(0.1), lineWidth: 0.75)
                                    )
                                    .matchedGeometryEffect(id: "settingsSeg", in: segNS)
                            }
                        }
                        .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.96))
                .focusEffectDisabled()
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.black.opacity(0.42)))
        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75))
    }
}

struct SettingsIconSegmentedControl<T: Hashable>: View {
    @Binding var selection: T
    let options: [(T, String, String)]

    var body: some View {
        SettingsSegmentedControl(
            selection: $selection,
            options: options.map { ($0.0, $0.1) }
        )
    }
}

struct SettingsPillToggle: View {
    @Binding var selection: Bool
    let leftLabel: String
    let rightLabel: String

    var body: some View {
        SettingsSegmentedControl(
            selection: $selection,
            options: [(false, leftLabel), (true, rightLabel)],
            lightPill: true
        )
    }
}

struct SettingsVisualCard<Thumbnail: View>: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void
    @ViewBuilder let thumbnail: () -> Thumbnail
    @State private var isHovered = false

    private var cardFill: Color {
        if isSelected { return Color.white.opacity(0.075) }
        return isHovered ? Color.white.opacity(0.05) : Color.white.opacity(0.025)
    }

    private var cardStroke: Color {
        if isSelected { return Color.white.opacity(0.85) }
        return isHovered ? Color.white.opacity(0.18) : Color.white.opacity(0.07)
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                thumbnailBox
                Text(label)
                    .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
                    .lineLimit(1)
            }
            .padding(9)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(cardFill))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(cardStroke, lineWidth: isSelected ? 1.5 : 1)
            )
            .offset(y: isHovered && !isSelected && !MagnetiteMotion.reduceMotion ? -1 : 0)
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.975))
        .focusEffectDisabled()
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.16)) { isHovered = hovering }
        }
    }

    private var thumbnailBox: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color(red: 27 / 255, green: 36 / 255, blue: 57 / 255), Color(red: 14 / 255, green: 19 / 255, blue: 32 / 255)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
            thumbnail()
        }
        .frame(height: 46)
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75)
        )
    }
}
