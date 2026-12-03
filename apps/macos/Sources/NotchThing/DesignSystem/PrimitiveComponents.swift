import SwiftUI

private struct PressedScaleButtonStyle: ButtonStyle {
    let pressedScale: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1.0)
            .animation(MagnetiteMotion.primitive, value: configuration.isPressed)
    }
}

struct IconHaloButton: View {
    let systemName: String
    let label: String
    var size: CGFloat = 15
    var isActive: Bool = false
    var tint: Color = MagnetiteColor.textPrimary
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size, weight: .medium))
                .foregroundStyle(isActive ? Color.white : tint)
                .contentTransition(MagnetiteMotion.reduceMotion ? .identity : .symbolEffect(.replace.downUp))
                .symbolEffect(.bounce, value: MagnetiteMotion.reduceMotion ? false : isActive)
                .frame(width: 30, height: 30)
                .background(
                    Circle()
                        .fill(isActive ? MagnetiteColor.haloActive : (isHovered ? MagnetiteColor.haloHover : .clear))
                )
                .scaleEffect(isHovered && !MagnetiteMotion.reduceMotion ? 1.08 : 1.0)
                .rotationEffect(.degrees(isHovered && !MagnetiteMotion.reduceMotion && systemName == "quote.bubble" ? -6 : 0))
                .contentShape(Circle())
        }
        .buttonStyle(PressedScaleButtonStyle(pressedScale: 0.86))
        .accessibilityLabel(label)
        .onHover { hovering in
            withAnimation(MagnetiteMotion.snap) { isHovered = hovering }
        }
    }
}

struct FourBarEqualizer: View {
    let isPlaying: Bool
    var isDimmed: Bool = false
    var tint: Color = MagnetiteColor.equalizerGreen

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.12, paused: !isPlaying || MagnetiteMotion.reduceMotion)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            HStack(alignment: .center, spacing: 2.5) {
                ForEach(0..<4, id: \.self) { idx in
                    let h: CGFloat = isPlaying ? CGFloat(5 + 8 * abs(sin(t * 4.2 + Double(idx) * 0.9))) : 4
                    Capsule(style: .continuous)
                        .fill(tint.opacity(isDimmed ? 0.65 : 1.0))
                        .frame(width: 2.5, height: h)
                        .animation(.easeOut(duration: 0.22), value: isPlaying)
                }
            }
            .frame(height: 14)
        }
    }
}

struct PrecisionPillScrub: View {
    let elapsed: Double
    let duration: Double
    var isAd: Bool = false
    let onSeek: (Double) -> Void

    @State private var isHovering = false
    @State private var dragFraction: Double?

    private var progress: Double {
        if let dragFraction { return dragFraction }
        guard duration > 0 else { return 0 }
        return min(1, max(0, elapsed / duration))
    }

    var body: some View {
        HStack(spacing: MagnetiteSpace.s3) {
            Text(Self.formatTime(dragFraction.map { $0 * duration } ?? elapsed))
                .font(MagnetiteFont.timestamp)
                .foregroundStyle(MagnetiteColor.textSecondary)

            GeometryReader { geo in
                let width = max(1, geo.size.width)
                let fillW = max(0, min(width, width * progress))
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.12))
                        .frame(height: isHovering || dragFraction != nil ? 7 : 4)
                    Capsule(style: .continuous)
                        .fill(isAd ? MagnetiteColor.warning : MagnetiteColor.textPrimary)
                        .frame(width: fillW, height: isHovering || dragFraction != nil ? 7 : 4)
                    if isHovering || dragFraction != nil {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 10, height: 10)
                            .offset(x: max(0, fillW - 5))
                            .transition(MagnetiteMotion.reduceMotion ? .opacity : .scale)
                    }
                }
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { val in
                            dragFraction = min(1, max(0, val.location.x / width))
                        }
                        .onEnded { val in
                            let frac = min(1, max(0, val.location.x / width))
                            dragFraction = nil
                            onSeek(frac * max(duration, 1))
                        }
                )
            }
            .frame(height: 16)
            .onHover { hov in
                withAnimation(MagnetiteMotion.snap) { isHovering = hov }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Playback position")
            .accessibilityValue("\(Self.formatTime(elapsed)) of \(Self.formatTime(duration))")
            .accessibilityAdjustableAction { dir in
                let delta: Double = (dir == .increment) ? 5 : -5
                onSeek(max(0, min(duration, elapsed + delta)))
            }

            Text(Self.formatTime(duration))
                .font(MagnetiteFont.timestamp)
                .foregroundStyle(MagnetiteColor.textSecondary)
        }
    }

    static func formatTime(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

struct PrimaryPillButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(MagnetiteFont.chip.weight(.semibold))
                .foregroundStyle(Color(red: 5 / 255, green: 6 / 255, blue: 8 / 255))
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Capsule(style: .continuous).fill(MagnetiteColor.textPrimary))
        }
        .buttonStyle(PressedScaleButtonStyle(pressedScale: 0.97))
    }
}

struct SoftPillButton: View {
    let title: String
    var isSelected: Bool = false
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(MagnetiteFont.chip)
                .foregroundStyle(isSelected ? Color(red: 5 / 255, green: 6 / 255, blue: 8 / 255) : MagnetiteColor.textPrimary)
                .padding(.horizontal, 11)
                .padding(.vertical, 5)
                .background(
                    Capsule(style: .continuous)
                        .fill(isSelected ? MagnetiteColor.textPrimary : Color.white.opacity(isHovered ? 0.14 : 0.08))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(MagnetiteColor.borderRim, lineWidth: isSelected ? 0 : 0.5)
                )
        }
        .buttonStyle(.plain)
        .onHover { hov in withAnimation(MagnetiteMotion.primitive) { isHovered = hov } }
    }
}

struct NotchArtworkTile: View {
    let size: CGFloat
    let radius: CGFloat
    var artworkURLString: String?

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        Color(red: 20 / 255, green: 20 / 255, blue: 24 / 255)
            .overlay {
                if let str = artworkURLString, let url = URL(string: str) {
                    AsyncImage(url: url) { phase in
                        if let image = phase.image {
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: size, height: size)
                                .clipped()
                        } else {
                            fallbackIcon
                        }
                    }
                } else {
                    fallbackIcon
                }
            }
            .frame(width: size, height: size)
            .clipShape(shape)
            .overlay(
                shape
                    .inset(by: 0.5)
                    .stroke(Color.white.opacity(0.14), lineWidth: 1)
            )
    }

    private var fallbackIcon: some View {
        Image(systemName: "music.note")
            .font(.system(size: size * 0.42))
            .foregroundStyle(Color.white.opacity(0.24))
    }
}
