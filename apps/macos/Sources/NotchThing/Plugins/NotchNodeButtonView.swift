import SwiftUI

/// Declarative button renderer for `NotchNode.button` across all styles and sizes.
struct NotchNodeButtonView: View {
    @Environment(\.notchStyle) private var look
    let label: String
    let icon: String?
    let style: String?
    let color: NotchColorToken?
    let size: NotchTextSize?
    let active: Bool?
    let disabled: Bool?
    let a11yLabel: String?
    let a11yHint: String?
    var menuItems: [NotchMenuItem]?
    var onMenuAction: ((String, String?) -> Void)?
    let resolveColor: (NotchColorToken) -> Color
    let onTap: () -> Void

    @State private var spinAngle: Double = 0
    @State private var haloBurst: CGFloat = 0

    var body: some View {
        let isDisabled = disabled == true
        Group {
            if style == "orb" || style == "orb_amber" || style == "orb_amber_solid" {
                NotchOrbButton(
                    label: label,
                    icon: icon,
                    style: style ?? "orb",
                    amber: look.gauge(color ?? .amber),
                    action: onTap
                )
            } else if style == "check" || (style?.hasPrefix("check_") == true) {
                let isOn = active ?? (style?.hasPrefix("check_on_") == true)
                let legacyKey = style?.replacingOccurrences(of: isOn ? "check_on_" : "check_off_", with: "") ?? ""
                let token = color ?? NotchColorToken(rawValue: legacyKey) ?? .green
                let dim: CGFloat = (size == .xs || label == "sm") ? 20 : ((size == .sm || label == "md") ? 22 : 28)
                NotchCheckButton(checked: isOn, tint: resolveColor(token), glyph: look.onFill(token), size: dim, accessibilityLabel: a11yLabel ?? icon ?? label, action: onTap)
            } else if let menuItems, !menuItems.isEmpty {
                Menu {
                    notchMenuButtons(items: menuItems) { actionId, payloadJSON in
                        onMenuAction?(actionId, payloadJSON)
                    }
                } label: {
                    buttonLabel
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .focusEffectDisabled()
            } else {
                Button(action: onTap) {
                    buttonLabel
                }
                .buttonStyle(MagnetiteTabButtonStyle(pressedScale: style == "icon_halo" ? 0.86 : 0.95))
                .focusEffectDisabled()
            }
        }
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.35 : 1.0)
        .accessibilityLabel(a11yLabel ?? (label.isEmpty ? (icon ?? "Button") : label))
        .accessibilityHint(a11yHint ?? "")
    }

    @ViewBuilder
    private var buttonLabel: some View {
        let amber = look.gauge(.amber)
        switch style {
        case "text_active", "text_muted":
            let isOn = active ?? (style == "text_active")
            VStack(spacing: 3) {
                Text(label)
                    .font(.system(size: 10.5, weight: isOn ? .bold : .medium))
                    .foregroundStyle(isOn ? amber : look.text(0.38))
                Capsule(style: .continuous)
                    .fill(amber)
                    .frame(width: isOn ? 16 : 0, height: 2)
                    .shadow(color: isOn && look.isStandard ? amber.opacity(0.75) : .clear, radius: 4)
                    .opacity(isOn ? 1 : 0)
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
            .animation(MagnetiteMotion.morph, value: isOn)
        case "icon_halo":
            iconHaloLabel
        case "chip", "chip_active":
            let isOn = active ?? (style == "chip_active")
            HStack(spacing: 5) {
                if let color {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(isOn && !look.isStandard ? look.onInk : resolveColor(color))
                        .frame(width: 7, height: 7)
                }
                Text(label)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(isOn ? (look.isStandard ? Color(red: 5 / 255, green: 6 / 255, blue: 8 / 255) : look.onInk) : look.text(0.88))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(isOn ? look.ink : look.wash(0.08), in: Capsule())
        case "destructive":
            HStack(spacing: 4) {
                if let icon { Image(systemName: icon).font(.system(size: 11, weight: .medium)) }
                if !label.isEmpty { Text(label).font(.system(size: 11.5, weight: .medium)) }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(resolveColor(.red).opacity(0.16), in: Capsule())
            .foregroundStyle(resolveColor(.red))
        default:
            defaultPillLabel
        }
    }

    private var iconHaloLabel: some View {
        let isOn = active ?? (label == "active")
        let tint = color.map(resolveColor)
        let isSpinning = isOn && icon == "arrow.clockwise" && !MagnetiteMotion.reduceMotion
        let isSuccessCheck = icon == "checkmark" && tint != nil
        let fgColor: Color = tint ?? look.text(isOn ? 0.95 : 0.55)
        let bgColor: Color = tint.map { $0.opacity(isSuccessCheck ? 0.2 : 0.14) } ?? look.wash(isOn ? 0.14 : 0.05)

        return ZStack {
            if let tint, haloBurst > 0 {
                Circle()
                    .strokeBorder(tint.opacity(max(0, 1 - haloBurst) * 0.85), lineWidth: 1.5)
                    .frame(width: 24 + haloBurst * 12, height: 24 + haloBurst * 12)
                    .allowsHitTesting(false)
            }
            Image(systemName: icon ?? "circle")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(fgColor)
                .contentTransition(MagnetiteMotion.reduceMotion ? .identity : .symbolEffect(.replace))
                .rotationEffect(.degrees(isSpinning ? spinAngle : 0))
                .frame(width: 24, height: 24)
                .background(Circle().fill(bgColor))
        }
        .frame(width: 24, height: 24)
        .animation(MagnetiteMotion.sequoiaSilk, value: icon)
        .animation(MagnetiteMotion.sequoiaSilk, value: color)
        .onChange(of: isSpinning) { _, spinning in
            if spinning {
                spinAngle = 0
                withAnimation(.linear(duration: 0.85).repeatForever(autoreverses: false)) { spinAngle = 360 }
            } else {
                withAnimation(.easeOut(duration: 0.2)) { spinAngle = 0 }
            }
        }
        .onChange(of: isSuccessCheck) { _, checked in
            if !checked {
                haloBurst = 0
                return
            }
            guard !MagnetiteMotion.reduceMotion else { return }
            haloBurst = 0.01
            withAnimation(.easeOut(duration: 0.48)) { haloBurst = 1.0 }
        }
        .onAppear {
            if isSpinning {
                withAnimation(.linear(duration: 0.85).repeatForever(autoreverses: false)) { spinAngle = 360 }
            }
        }
    }

    private var defaultPillLabel: some View {
        let tint = color.map(resolveColor)
        let isPrimary = style == "primary"
        let isGhost = style == "ghost"
        let isXS = size == .xs
        let bgColor: Color = {
            if let tint { return tint.opacity(0.2) }
            if isPrimary { return look.isStandard ? Color.white : look.ink }
            if isGhost { return Color.clear }
            return look.wash(0.12)
        }()
        let fgColor: Color = {
            if let tint { return tint }
            return isPrimary ? look.onInk : (isGhost ? look.text(0.72) : (look.isStandard ? Color.white : look.ink))
        }()

        return HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: isXS ? 10 : 11, weight: .semibold))
                    .contentTransition(MagnetiteMotion.reduceMotion ? .identity : .symbolEffect(.replace))
            }
            Text(label)
                .font(.system(size: isXS ? 10.5 : 11.5, weight: isXS ? .medium : .semibold, design: isXS ? .monospaced : .default))
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .padding(.horizontal, isGhost ? 4 : 12)
        .padding(.vertical, isGhost ? 2 : 5)
        .background(bgColor, in: Capsule())
        .foregroundStyle(fgColor)
        .animation(MagnetiteMotion.sequoiaSilk, value: label)
        .animation(MagnetiteMotion.sequoiaSilk, value: color)
    }
}

@ViewBuilder
func notchMenuButtons(
    items: [NotchMenuItem],
    onAction: @escaping (String, String?) -> Void
) -> some View {
    ForEach(Array(items.enumerated()), id: \.offset) { _, item in
        Button(role: item.destructive == true ? .destructive : nil) {
            onAction(item.actionId, item.payloadJSON)
        } label: {
            if let icon = item.icon {
                Label(item.label, systemImage: icon)
            } else {
                Text(item.label)
            }
        }
    }
}
