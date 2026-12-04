import SwiftUI

/// Tactile Apple Watch-style circular orb button with spring press, hover lift,
/// SF Symbol replace morph, counter-clockwise reset spin, and ambient running halo.
struct NotchOrbButton: View {
    let label: String
    let icon: String?
    let style: String
    let amber: Color
    let action: () -> Void

    @State private var isHovered = false
    @State private var resetRotation: Double = 0
    @State private var breathing = false

    private var isSolidAmber: Bool { style == "orb_amber_solid" }
    private var isAmber: Bool { style == "orb_amber" || isSolidAmber }
    private var diameter: CGFloat { isAmber ? 46 : 38 }

    var body: some View {
        Button {
            if icon == "arrow.counterclockwise", !MagnetiteMotion.reduceMotion {
                withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) {
                    resetRotation -= 360
                }
            }
            action()
        } label: {
            ZStack {
                if isSolidAmber, !MagnetiteMotion.reduceMotion {
                    Circle()
                        .fill(amber.opacity(breathing ? 0.34 : 0.16))
                        .frame(width: diameter + 10, height: diameter + 10)
                        .blur(radius: 8)
                        .scaleEffect(breathing ? 1.12 : 0.96)
                }
                ZStack {
                    if let icon, !icon.isEmpty {
                        Image(systemName: icon)
                            .font(.system(size: isAmber ? 15 : 13, weight: isAmber ? .bold : .semibold))
                            .contentTransition(.symbolEffect(.replace))
                            .rotationEffect(.degrees(resetRotation))
                    } else {
                        Text(label)
                            .font(.system(size: isAmber ? 13 : 11.5, weight: isAmber ? .bold : .semibold))
                    }
                }
                .foregroundStyle(isSolidAmber ? Color.black : (isAmber ? amber : Color.white.opacity(isHovered ? 1.0 : 0.85)))
                .frame(width: diameter, height: diameter)
                .background(backgroundFill, in: Circle())
                .overlay(
                    Circle().strokeBorder(
                        isAmber && !isSolidAmber ? amber.opacity(isHovered ? 0.62 : 0.42) : .clear,
                        lineWidth: 1
                    )
                )
                .shadow(color: isSolidAmber ? amber.opacity(0.45) : .clear, radius: 14)
            }
            .scaleEffect(isHovered && !MagnetiteMotion.reduceMotion ? 1.07 : 1.0)
            .animation(.spring(response: 0.24, dampingFraction: 0.74), value: isHovered)
            .animation(.spring(response: 0.30, dampingFraction: 0.78), value: isSolidAmber)
        }
        .buttonStyle(OrbPressButtonStyle())
        .focusEffectDisabled()
        .onHover { hovering in isHovered = hovering }
        .onAppear { startBreathingIfNeeded() }
        .onChange(of: isSolidAmber) { _, _ in startBreathingIfNeeded() }
    }

    private var backgroundFill: Color {
        if isSolidAmber { return amber }
        if isAmber { return amber.opacity(isHovered ? 0.28 : 0.20) }
        return Color.white.opacity(isHovered ? 0.17 : 0.09)
    }

    private func startBreathingIfNeeded() {
        guard isSolidAmber, !MagnetiteMotion.reduceMotion else {
            breathing = false
            return
        }
        withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
            breathing = true
        }
    }
}

private struct OrbPressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !MagnetiteMotion.reduceMotion ? 0.89 : 1.0)
            .animation(.spring(response: 0.20, dampingFraction: 0.68), value: configuration.isPressed)
    }
}

/// 41-tick Apple Watch Precision Dial with glowing white-amber lead needle and smooth cascade.
struct NotchPrecisionRuler: View {
    let value: Double
    let ticks: Int
    let accent: Color

    var body: some View {
        let count = max(12, min(61, ticks))
        let clamped = max(0, min(1, value))
        let filled = max(1, Int((clamped * Double(count)).rounded()))

        HStack(alignment: .bottom, spacing: 0) {
            ForEach(0..<count, id: \.self) { idx in
                let isMajor = idx % 5 == 0
                let isFilled = idx < filled
                let isLead = idx == filled - 1
                Capsule(style: .continuous)
                    .fill(isLead ? Color.white : (isFilled ? accent : Color.white.opacity(isMajor ? 0.30 : 0.16)))
                    .frame(width: isLead ? 2.0 : 1.5, height: isLead ? 19 : (isMajor ? 14 : 8))
                    .shadow(color: isLead ? accent.opacity(0.85) : (isFilled ? accent.opacity(0.45) : .clear), radius: isLead ? 5 : 3)
                if idx < count - 1 {
                    Spacer(minLength: 0)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 20, alignment: .bottom)
        .animation(
            MagnetiteMotion.reduceMotion ? .none : .spring(response: 0.30, dampingFraction: 0.82),
            value: filled
        )
    }
}

/// Pulsing live status dot for active plugin badges.
struct PulsingBadgeDot: View {
    let color: Color
    @AppStorage(NotchSettingsKey.statusSignalStyle) private var statusSignalStyle = NotchSettingsDefaults.statusSignalStyle
    @State private var pulsing = false

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 6, height: 6)
            .shadow(color: color.opacity(pulsing ? 0.85 : 0.25), radius: pulsing ? 5 : 1)
            .scaleEffect(pulsing ? 1.24 : 1.0)
            .onAppear {
                guard !MagnetiteMotion.reduceMotion, statusSignalStyle == "alive" else { return }
                withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                    pulsing = true
                }
            }
    }
}

/// Generic visionOS Fluid Float row with borderless soft surface fill, 3px blur-dissolve action reveal,
/// optional row tap, and unified inline detail accordion.
struct NotchHoverRowView: View {
    let spacing: CGFloat
    let content: [NotchNode]
    let trailing: NotchNode?
    let actions: [NotchNode]
    let tapActionId: String?
    let tapPayloadJSON: String?
    let detail: NotchNode?
    var contextMenu: [NotchMenuItem]?
    let onAction: (String, String?) -> Void

    @State private var isHovered = false

    private var reduceMotion: Bool { MagnetiteMotion.reduceMotion }
    private var isExpanded: Bool { detail != nil }
    private var isInteractiveRow: Bool { !(tapActionId ?? "").isEmpty || isExpanded }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: spacing) {
                ForEach(Array(content.enumerated()), id: \.offset) { _, child in
                    NotchNodeRenderer(node: child, onAction: onAction)
                }
                Spacer(minLength: 6)
                ZStack(alignment: .trailing) {
                    if let trailing {
                        NotchNodeRenderer(node: trailing, onAction: onAction)
                            .opacity(isHovered ? 0 : 1)
                            .blur(radius: isHovered && !reduceMotion ? 2 : 0)
                            .offset(x: isHovered && !reduceMotion ? -3 : 0)
                            .allowsHitTesting(!isHovered)
                            .animation(reduceMotion ? .none : .spring(duration: 0.42, bounce: 0.0), value: isHovered)
                    }
                    if !actions.isEmpty {
                        HStack(spacing: 6) {
                            ForEach(Array(actions.enumerated()), id: \.offset) { idx, actionNode in
                                NotchNodeRenderer(node: actionNode, onAction: onAction)
                                    .opacity(isHovered ? 1 : 0)
                                    .blur(radius: isHovered || reduceMotion ? 0 : 3)
                                    .scaleEffect(isHovered || reduceMotion ? 1.0 : 0.92)
                                    .animation(
                                        reduceMotion
                                            ? .none
                                            : .spring(duration: 0.48, bounce: 0.08).delay(isHovered ? Double(idx) * 0.045 : 0),
                                        value: isHovered
                                    )
                            }
                        }
                        .allowsHitTesting(isHovered)
                    }
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)

            if let detail {
                VStack(alignment: .leading, spacing: 0) {
                    Rectangle()
                        .fill(Color.white.opacity(0.075))
                        .frame(height: 0.75)
                        .padding(.leading, 32)
                        .padding(.trailing, 9)
                    NotchNodeRenderer(node: detail, onAction: onAction)
                        .padding(.leading, 32)
                        .padding(.trailing, 9)
                        .padding(.top, 6)
                        .padding(.bottom, 7)
                }
                .transition(
                    reduceMotion
                        ? .opacity
                        : .asymmetric(
                            insertion: .opacity.combined(with: .move(edge: .top)),
                            removal: .opacity
                        )
                )
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(Color.white.opacity(isExpanded ? 0.068 : (isHovered && isInteractiveRow ? 0.055 : 0)))
        )
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .animation(MagnetiteMotion.sequoiaSilk, value: isHovered)
        .animation(MagnetiteMotion.sequoiaSilk, value: isExpanded)
        .onHover { hovering in
            isHovered = hovering
        }
        .onTapGesture {
            if let tapActionId, !tapActionId.isEmpty {
                onAction(tapActionId, tapPayloadJSON)
            }
        }
        .contextMenu {
            if let menu = contextMenu, !menu.isEmpty {
                notchMenuButtons(items: menu, onAction: onAction)
            }
        }
    }
}

/// VisionOS-style animated progress bar (`0 -> value` smooth spring fill + subtle one-shot specular sheen).
struct NotchAnimatedProgressBar: View {
    let value: Double
    let color: Color

    @State private var displayedValue: Double = 0
    @State private var sheenOffset: CGFloat = -1.2

    private var clamped: Double { max(0, min(1, value)) }
    private var reduceMotion: Bool { MagnetiteMotion.reduceMotion }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.10))
                Capsule()
                    .fill(color)
                    .overlay {
                        if !reduceMotion {
                            LinearGradient(
                                colors: [.clear, Color.white.opacity(0.40), .clear],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                            .frame(width: max(24, geo.size.width * 0.35))
                            .offset(x: sheenOffset * geo.size.width)
                        }
                    }
                    .clipShape(Capsule())
                    .frame(width: geo.size.width * CGFloat(displayedValue))
            }
        }
        .frame(height: 4)
        .onAppear { animateFill() }
        .onChange(of: clamped) { _, _ in animateFill() }
    }

    private func animateFill() {
        if reduceMotion {
            displayedValue = clamped
            return
        }
        withAnimation(.spring(duration: 0.74, bounce: 0.04)) {
            displayedValue = clamped
        }
        sheenOffset = -1.2
        withAnimation(.easeOut(duration: 0.90).delay(0.16)) {
            sheenOffset = 1.4
        }
    }
}
