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
    @Environment(\.notchStyle) private var look
    let systemName: String
    let label: String
    var size: CGFloat = 15
    var isActive: Bool = false
    /// `nil` is the card's own text color.
    var tint: Color?
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size, weight: .medium))
                .foregroundStyle(isActive ? (look.isStandard ? Color.white : look.ink) : (tint ?? look.ink))
                .contentTransition(MagnetiteMotion.reduceMotion ? .identity : .symbolEffect(.replace.downUp))
                .symbolEffect(.bounce, value: MagnetiteMotion.reduceMotion ? false : isActive)
                .frame(width: 30, height: 30)
                .background(
                    Circle()
                        .fill(isActive ? look.wash(0.16) : (isHovered ? look.wash(0.10) : .clear))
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
    @Environment(\.notchStyle) private var look
    let isPlaying: Bool
    var isDimmed: Bool = false
    /// Previews show the bars mid-beat.
    var isStill = false
    var tint: Color = MagnetiteColor.equalizerGreen

    var body: some View {
        let mode: EqualizerLayer.Mode = !isPlaying ? .paused : (isStill || MagnetiteMotion.reduceMotion ? .still : .playing)
        EqualizerLayer(mode: mode, color: tint.opacity(isDimmed ? 0.65 : 1.0), radius: look.segmented ? 0 : 1.25)
            .frame(width: 17.5, height: 14)
    }
}

struct PrecisionPillScrub: View {
    @Environment(\.notchStyle) private var look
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
                .foregroundStyle(look.sub)

            GeometryReader { geo in
                let width = max(1, geo.size.width)
                let fillW = max(0, min(width, width * progress))
                ZStack(alignment: .leading) {
                    StyleGaugeBar(fraction: progress, fill: isAd ? look.warning : look.ink, track: look.track(0.12))
                        .frame(height: isHovering || dragFraction != nil ? 7 : 4)
                    if isHovering || dragFraction != nil {
                        Circle()
                            .fill(look.isStandard ? Color.white : look.ink)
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
                .foregroundStyle(look.sub)
        }
    }

    static func formatTime(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

struct PrimaryPillButton: View {
    @Environment(\.notchStyle) private var look
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(MagnetiteFont.chip.weight(.semibold))
                .foregroundStyle(look.isStandard ? Color(red: 5 / 255, green: 6 / 255, blue: 8 / 255) : look.onInk)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Capsule(style: .continuous).fill(look.ink))
        }
        .buttonStyle(PressedScaleButtonStyle(pressedScale: 0.97))
    }
}

struct SoftPillButton: View {
    @Environment(\.notchStyle) private var look
    let title: String
    var isSelected: Bool = false
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(MagnetiteFont.chip)
                .foregroundStyle(isSelected ? (look.isStandard ? Color(red: 5 / 255, green: 6 / 255, blue: 8 / 255) : look.onInk) : look.ink)
                .padding(.horizontal, 11)
                .padding(.vertical, 5)
                .background(
                    Capsule(style: .continuous)
                        .fill(isSelected ? look.ink : look.wash(isHovered ? 0.14 : 0.08))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(look.wash(0.14), lineWidth: isSelected ? 0 : 0.5)
                )
        }
        .buttonStyle(.plain)
        .onHover { hov in withAnimation(MagnetiteMotion.primitive) { isHovered = hov } }
    }
}

struct NotchArtworkTile: View {
    @Environment(\.notchStyle) private var look
    let size: CGFloat
    let radius: CGFloat
    var artworkURLString: String?

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: look.segmented ? 2 : radius, style: .continuous)
        (look.isStandard ? Color(red: 20 / 255, green: 20 / 255, blue: 24 / 255) : look.wash(0.10))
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
            .styledCover(look)
            .clipShape(shape)
            .overlay(
                shape
                    .inset(by: 0.5)
                    .stroke(look.wash(0.14), lineWidth: 1)
            )
    }

    private var fallbackIcon: some View {
        Image(systemName: "music.note")
            .font(.system(size: size * 0.42))
            .foregroundStyle(look.text(0.24))
    }
}
