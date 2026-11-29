import SwiftUI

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
    var footnote: String?
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(MagnetiteColor.textPrimary)
                .padding(.leading, 2)
            content()
            if let footnote {
                HStack(spacing: 5) {
                    Image(systemName: "info.circle").font(.system(size: 10.5))
                    Text(footnote).font(.system(size: 11))
                }
                .foregroundStyle(MagnetiteColor.textMuted)
                .padding(.leading, 4)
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
                .fill(Color(red: 22 / 255, green: 22 / 255, blue: 29 / 255))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.07), lineWidth: 1)
        )
    }
}

struct SettingsRow<Control: View>: View {
    let title: String
    var subtitle: String?
    var isLast: Bool = false
    @ViewBuilder let control: () -> Control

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
                }
            }
            Spacer(minLength: 8)
            control()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .overlay(alignment: .bottom) {
            if !isLast {
                Rectangle()
                    .fill(Color.white.opacity(0.06))
                    .frame(height: 0.5)
                    .padding(.leading, 14)
            }
        }
    }
}

struct SettingsMenuRow: View {
    let title: String
    @Binding var selection: String
    let options: [(String, String)]
    var isLast: Bool = false

    private var currentLabel: String {
        options.first(where: { $0.0 == selection })?.1 ?? selection
    }

    var body: some View {
        SettingsRow(title: title, isLast: isLast) {
            HStack(spacing: 5) {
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
                    Text(currentLabel)
                        .font(.system(size: 12.5, weight: .regular))
                        .foregroundStyle(MagnetiteColor.textPrimary)
                        .contentTransition(.interpolate)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .focusEffectDisabled()

                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(MagnetiteColor.textSecondary)
                    .allowsHitTesting(false)
            }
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

    var body: some View {
        SettingsRow(title: title, isLast: isLast) {
            HStack(spacing: 10) {
                Slider(value: $value, in: range, step: step)
                    .frame(width: 145)
                    .tint(MagnetiteColor.textPrimary)
                    .focusEffectDisabled()
                Text("\(Int(value)) \(unit)")
                    .font(MagnetiteFont.timestamp)
                    .foregroundStyle(MagnetiteColor.textSecondary)
                    .contentTransition(.numericText(value: value))
                    .animation(MagnetiteMotion.snap, value: value)
                    .frame(width: 46, alignment: .trailing)
            }
        }
    }
}

struct SettingsIconSegmentedControl<T: Hashable>: View {
    @Binding var selection: T
    let options: [(T, String, String)]
    @Namespace private var segNS

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.0) { value, label, icon in
                let isSelected = selection == value
                Button {
                    withAnimation(MagnetiteMotion.snap) { selection = value }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: icon).font(.system(size: 10.5, weight: .medium))
                        Text(label).font(.system(size: 11.5, weight: isSelected ? .semibold : .medium))
                    }
                    .foregroundStyle(isSelected ? .white : MagnetiteColor.textSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background {
                        if isSelected {
                            Capsule(style: .continuous)
                                .fill(Color(red: 59 / 255, green: 130 / 255, blue: 246 / 255))
                                .matchedGeometryEffect(id: "segHighlight", in: segNS)
                        }
                    }
                    .contentShape(Capsule(style: .continuous))
                }
                .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.96))
                .focusEffectDisabled()
            }
        }
        .padding(2)
        .background(Capsule(style: .continuous).fill(Color.black.opacity(0.35)))
        .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75))
    }
}

struct SettingsPillToggle: View {
    @Binding var selection: Bool
    let leftLabel: String
    let rightLabel: String
    @Namespace private var pillNS

    var body: some View {
        HStack(spacing: 2) {
            pillButton(title: leftLabel, active: !selection) { selection = false }
            pillButton(title: rightLabel, active: selection) { selection = true }
        }
        .padding(2)
        .background(Capsule(style: .continuous).fill(Color.black.opacity(0.45)))
        .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(0.09), lineWidth: 0.75))
    }

    private func pillButton(title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(MagnetiteMotion.snap, action)
        } label: {
            Text(title)
                .font(.system(size: 10.5, weight: active ? .semibold : .medium))
                .foregroundStyle(active ? Color(red: 10 / 255, green: 10 / 255, blue: 14 / 255) : MagnetiteColor.textSecondary)
                .padding(.horizontal, 9)
                .padding(.vertical, 3.5)
                .background {
                    if active {
                        Capsule(style: .continuous)
                            .fill(MagnetiteColor.textPrimary)
                            .matchedGeometryEffect(id: "pillToggle", in: pillNS)
                    }
                }
                .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.96))
        .focusEffectDisabled()
    }
}
