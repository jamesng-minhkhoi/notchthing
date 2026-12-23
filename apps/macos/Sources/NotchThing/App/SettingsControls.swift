import SwiftUI

// MARK: - Switch (32×18, ink ON / 14% OFF, never system blue)

struct SettingsSwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View { SettingsSwitchBody(configuration: configuration) }
}

private struct SettingsSwitchBody: View {
    @Environment(\.notchStyle) private var look
    let configuration: ToggleStyleConfiguration

    var body: some View {
        let isOn = configuration.isOn
        Button {
            withAnimation(MagnetiteMotion.primitive) { configuration.isOn.toggle() }
        } label: {
            Capsule(style: .continuous)
                .fill(isOn ? ink : (look.isStandard ? SettingsPalette.controlTrack : look.track(0.14)))
                .frame(width: 32, height: 18)
                .overlay(alignment: isOn ? .trailing : .leading) {
                    Circle()
                        .fill(isOn ? (look.isStandard ? SettingsPalette.paper : look.onInk) : ink)
                        .frame(width: 14, height: 14)
                        .padding(2)
                }
                .contentShape(Capsule())
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.94))
        .focusEffectDisabled()
        .animation(MagnetiteMotion.primitive, value: isOn)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
        }
    }

    private var ink: Color { look.isStandard ? SettingsPalette.ink : look.ink }
}

extension ToggleStyle where Self == SettingsSwitchStyle {
    static var settingsSwitch: SettingsSwitchStyle { SettingsSwitchStyle() }
}

/// Labelled switch shorthand: label is used for VoiceOver only.
struct SettingsSwitch: View {
    let label: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(label, isOn: $isOn).labelsHidden().toggleStyle(.settingsSwitch)
    }
}

// MARK: - Slider (4pt track @12%, ink fill, 10pt white thumb)

struct SettingsSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    var defaultValue: Double?

    private var fraction: Double {
        let span = range.upperBound - range.lowerBound
        return span > 0 ? (value - range.lowerBound) / span : 0
    }

    private func set(fraction f: Double) {
        let raw = range.lowerBound + min(max(f, 0), 1) * (range.upperBound - range.lowerBound)
        let stepped = (raw / step).rounded() * step
        let clamped = min(max(stepped, range.lowerBound), range.upperBound)
        if clamped != value { value = clamped }
    }

    var body: some View {
        GeometryReader { geo in
            let width = max(geo.size.width - 10, 1)
            ZStack(alignment: .leading) {
                Capsule().fill(SettingsPalette.ink.opacity(0.12)).frame(height: 4)
                Capsule().fill(SettingsPalette.ink).frame(width: 5 + width * fraction, height: 4)
                Circle().fill(Color.white).frame(width: 10, height: 10).offset(x: width * fraction)
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { g in set(fraction: (g.location.x - 5) / width) })
            .onTapGesture(count: 2) {
                if let defaultValue { withAnimation(MagnetiteMotion.snap) { value = defaultValue } }
            }
        }
        .frame(height: 18)
        .accessibilityElement()
        .accessibilityLabel(title)
        .accessibilityValue("\(Int(value))")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(value + step, range.upperBound)
            case .decrement: value = max(value - step, range.lowerBound)
            @unknown default: break
            }
        }
    }
}

// MARK: - Segmented (capsules; selected = ink fill, paper text)

struct SettingsSegmentedControl<T: Hashable>: View {
    @Binding var selection: T
    let options: [(T, String)]
    @Namespace private var segNS

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.0) { value, label in
                let isSelected = selection == value
                Button {
                    withAnimation(MagnetiteMotion.snap) { selection = value }
                } label: {
                    Text(label)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(isSelected ? SettingsPalette.paper : SettingsPalette.muted)
                        .padding(.horizontal, 10)
                        .frame(height: 22)
                        .background {
                            if isSelected {
                                Capsule(style: .continuous)
                                    .fill(SettingsPalette.ink)
                                    .matchedGeometryEffect(id: "settingsSeg", in: segNS)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.96))
                .focusEffectDisabled()
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(2)
        .background(Capsule(style: .continuous).fill(SettingsPalette.segmentTrack))
    }
}

// MARK: - Pills

/// Primary pill: `#F5F5F4` fill, paper text, 30pt tall. At most one per pane.
struct SettingsPrimaryPill: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(SettingsPalette.paper)
                .padding(.horizontal, 16)
                .frame(height: 30)
                .background(Capsule(style: .continuous).fill(SettingsPalette.pillFill))
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.97))
        .focusEffectDisabled()
    }
}

/// Secondary pill: quiet ink-on-8% capsule for every non-primary action.
struct SettingsSecondaryPill: View {
    let title: String
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(SettingsPalette.ink)
                .padding(.horizontal, 12)
                .frame(height: 26)
                .background(Capsule(style: .continuous).fill(SettingsPalette.ink.opacity(isHovered ? 0.13 : 0.08)))
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.97))
        .focusEffectDisabled()
        .onHover { hovering in withAnimation(MagnetiteMotion.primitive) { isHovered = hovering } }
    }
}

// MARK: - Motion helpers

extension AnyTransition {
    /// `text-states-swap`: in-place blurred vertical swap.
    static var settingsTextSwap: AnyTransition {
        guard !MagnetiteMotion.reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .modifier(active: SettingsRollModifier(y: 5, blur: 2, opacity: 0), identity: SettingsRollModifier(y: 0, blur: 0, opacity: 1)),
            removal: .modifier(active: SettingsRollModifier(y: -5, blur: 2, opacity: 0), identity: SettingsRollModifier(y: 0, blur: 0, opacity: 1))
        )
    }

    /// Vertical roll with 3pt blur on the outgoing word (heading phrase).
    static var settingsRoll: AnyTransition {
        guard !MagnetiteMotion.reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .modifier(active: SettingsRollModifier(y: 26, blur: 3, opacity: 0), identity: SettingsRollModifier(y: 0, blur: 0, opacity: 1)),
            removal: .modifier(active: SettingsRollModifier(y: -26, blur: 3, opacity: 0), identity: SettingsRollModifier(y: 0, blur: 0, opacity: 1))
        )
    }
}

struct SettingsRollModifier: ViewModifier {
    let y: CGFloat
    let blur: CGFloat
    let opacity: Double

    func body(content: Content) -> some View {
        content.offset(y: y).blur(radius: blur).opacity(opacity)
    }
}

/// `texts-reveal`: per-line blurred rise (40ms stagger, blur 2→0, y +6→0). Reduce Motion: 150ms opacity.
struct SettingsTextsReveal: ViewModifier {
    let line: Int
    @State private var shown = false

    func body(content: Content) -> some View {
        let reduce = MagnetiteMotion.reduceMotion
        content
            .opacity(shown ? 1 : 0)
            .blur(radius: shown || reduce ? 0 : 2)
            .offset(y: shown || reduce ? 0 : 6)
            .onAppear {
                let anim: Animation = reduce ? .easeOut(duration: 0.15) : MagnetiteMotion.subviewSlide.delay(Double(line) * 0.04)
                withAnimation(anim) { shown = true }
            }
    }
}

// MARK: - Pane heading (21pt medium, two tones)

struct SettingsPaneHeading<Line2: View, Accessory: View>: View {
    let title: String
    @ViewBuilder let line2: () -> Line2
    @ViewBuilder let accessory: () -> Accessory

    var body: some View {
        HStack(alignment: .bottom, spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .foregroundStyle(SettingsPalette.ink)
                    .frame(height: 26, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                    .modifier(SettingsTextsReveal(line: 0))
                line2()
                    .foregroundStyle(SettingsPalette.inkSoft)
                    .lineLimit(2)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: 26, alignment: .topLeading)
                    .modifier(SettingsTextsReveal(line: 1))
            }
            .font(.system(size: 21, weight: .medium))
            .tracking(-0.315)
            .frame(maxWidth: .infinity, alignment: .leading)
            accessory().padding(.bottom, 1)
        }
        .padding(.horizontal, 16)
    }
}

extension SettingsPaneHeading where Line2 == Text {
    init(title: String, description: String, @ViewBuilder accessory: @escaping () -> Accessory) {
        self.title = title
        self.line2 = { Text(description) }
        self.accessory = accessory
    }
}

extension SettingsPaneHeading where Line2 == Text, Accessory == EmptyView {
    init(title: String, description: String) {
        self.init(title: title, description: description) { EmptyView() }
    }
}
