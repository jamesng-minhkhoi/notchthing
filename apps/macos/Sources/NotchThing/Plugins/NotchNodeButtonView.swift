import SwiftUI

/// Declarative button renderer for `NotchNode.button` across all styles and sizes.
struct NotchNodeButtonView: View {
    let label: String
    let icon: String?
    let style: String?
    let color: NotchColorToken?
    let size: NotchTextSize?
    let active: Bool?
    let disabled: Bool?
    let a11yLabel: String?
    let a11yHint: String?
    let resolveColor: (NotchColorToken) -> Color
    let onTap: () -> Void

    var body: some View {
        let isDisabled = disabled == true
        Group {
            if style == "orb" || style == "orb_amber" || style == "orb_amber_solid" {
                NotchOrbButton(
                    label: label,
                    icon: icon,
                    style: style ?? "orb",
                    amber: resolveColor(color ?? .amber),
                    action: onTap
                )
            } else if style == "check" || (style?.hasPrefix("check_") == true) {
                let isOn = active ?? (style?.hasPrefix("check_on_") == true)
                let legacyKey = style?.replacingOccurrences(of: isOn ? "check_on_" : "check_off_", with: "") ?? ""
                let tint = resolveColor(color ?? NotchColorToken(rawValue: legacyKey) ?? .green)
                let dim: CGFloat = (size == .xs || label == "sm") ? 20 : ((size == .sm || label == "md") ? 22 : 28)
                NotchCheckButton(checked: isOn, tint: tint, size: dim, accessibilityLabel: icon ?? label, action: onTap)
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
        let amber = resolveColor(.amber)
        switch style {
        case "text_active", "text_muted":
            let isOn = active ?? (style == "text_active")
            VStack(spacing: 3) {
                Text(label)
                    .font(.system(size: 10.5, weight: isOn ? .bold : .medium))
                    .foregroundStyle(isOn ? amber : Color.white.opacity(0.38))
                Capsule(style: .continuous)
                    .fill(amber)
                    .frame(width: isOn ? 16 : 0, height: 2)
                    .shadow(color: isOn ? amber.opacity(0.75) : .clear, radius: 4)
                    .opacity(isOn ? 1 : 0)
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
            .animation(MagnetiteMotion.morph, value: isOn)
        case "icon_halo":
            let isOn = active ?? (label == "active")
            Image(systemName: icon ?? "circle")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.white.opacity(isOn ? 0.95 : 0.55))
                .frame(width: 24, height: 24)
                .background(Circle().fill(Color.white.opacity(isOn ? 0.14 : 0.05)))
        case "chip", "chip_active":
            let isOn = active ?? (style == "chip_active")
            HStack(spacing: 5) {
                if let color {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(resolveColor(color))
                        .frame(width: 7, height: 7)
                }
                Text(label)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(isOn ? Color(red: 5 / 255, green: 6 / 255, blue: 8 / 255) : Color.white.opacity(0.88))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(isOn ? Color(red: 237 / 255, green: 237 / 255, blue: 239 / 255) : Color.white.opacity(0.08), in: Capsule())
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
            HStack(spacing: 4) {
                if let icon { Image(systemName: icon).font(.system(size: 11, weight: .medium)) }
                Text(label).font(.system(size: 11.5, weight: .medium))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(style == "primary" ? Color.white : (style == "ghost" ? Color.clear : Color.white.opacity(0.12)), in: Capsule())
            .foregroundStyle(style == "primary" ? Color.black : Color.white)
        }
    }
}
