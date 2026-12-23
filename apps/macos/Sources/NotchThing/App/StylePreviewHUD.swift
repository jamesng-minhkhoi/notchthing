import SwiftUI

/// The open notch on the Settings stage, wearing one style. Cards are drawn by the same renderer and
/// backgrounds the real notch uses, so what people see here is what they get.
struct StylePreviewHUD: View {
    let look: NotchStyle

    private static let timer = NotchNode.vstack(spacing: 8, align: "center", padding: nil, children: [
        .ring(value: 0.72, label: "18:00", color: .amber, size: 68)
    ])
    private static let list = NotchNode.vstack(spacing: 9, align: "leading", padding: nil, children: [
        row("Design review", "62%", .green), row("Release notes", "18%", .amber), row("Inbox", "idle", .muted),
        .progress(value: 0.55, color: .green, interactive: nil, actionId: nil)
    ])

    private static func row(_ title: String, _ value: String, _ color: NotchColorToken) -> NotchNode {
        .hstack(spacing: 6, align: "center", padding: nil, children: [
            .text(value: title, size: .xs, weight: nil, color: .primary, mono: nil, lines: 1),
            .spacer(minLength: 4),
            .text(value: value, size: .xs, weight: "semibold", color: color, mono: true, lines: 1)
        ])
    }

    var body: some View {
        VStack(spacing: 8) {
            card { music }
            HStack(alignment: .top, spacing: 8) {
                card { titled("Timer", "25m", Self.timer) }
                card { titled("Today", "3", Self.list) }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .coordinateSpace(.named(StyleCard.space))
        .padding(.top, 34)
        .padding(.horizontal, 11)
        .padding(.bottom, 11)
        .frame(maxWidth: 350)
        .background(UnevenRoundedRectangle(bottomLeadingRadius: 22, bottomTrailingRadius: 22, style: .continuous).fill(.black))
        .padding(.horizontal, 12)
        .animation(MagnetiteMotion.primitive, value: look)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Preview of \(look.name)")
    }

    private func card(@ViewBuilder _ content: () -> some View) -> some View {
        content()
            .padding(11)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .styledContent(look)
            .background { StyleCardBackground(style: look) }
            .clipShape(RoundedRectangle(cornerRadius: look.radius, style: .continuous))
    }

    private var music: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: min(8, look.radius), style: .continuous)
                    .fill(LinearGradient(colors: [Color(red: 60 / 255, green: 122 / 255, blue: 150 / 255), Color(red: 20 / 255, green: 34 / 255, blue: 44 / 255)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .styledCover(look)
                    .frame(width: 34, height: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text("a little reason to be happy").font(.system(size: 11.5, weight: .semibold)).foregroundStyle(look.ink)
                    Text("Sailence · YouTube").font(.system(size: 10)).foregroundStyle(look.sub)
                }
                .lineLimit(1)
                Spacer(minLength: 4)
                FourBarEqualizer(isPlaying: true, isStill: true, tint: look.accent)
            }
            StyleGaugeBar(fraction: 0.38, fill: look.accent, track: look.track(0.14)).frame(height: 4)
        }
    }

    private func titled(_ title: String, _ status: String, _ node: NotchNode) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(title).font(.system(size: 11, weight: .semibold)).foregroundStyle(look.ink)
                Spacer(minLength: 4)
                Text(status).font(.system(size: 10, weight: .semibold, design: .monospaced)).foregroundStyle(look.sub)
            }
            NotchNodeRenderer(node: node, onAction: { _, _ in }).frame(maxWidth: .infinity)
        }
    }
}

/// Gallery thumbnail: the black notch holding a piece of the real card.
struct StyleThumbnail: View {
    let look: NotchStyle
    private var radius: CGFloat { look.radius < 10 ? 2 : 5 }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Capsule().fill(look.ink).frame(width: 18, height: 2.5)
                Spacer(minLength: 2)
                RoundedRectangle(cornerRadius: 1.5).fill(look.accent).frame(width: 7, height: 7)
            }
            StyleGaugeBar(fraction: 0.62, fill: look.accent, track: look.track(0.14)).frame(height: 2.5)
                .environment(\.notchStyle, look)
        }
        .padding(7)
        .background {
            if look.isStandard {
                Color(white: 0.07)
            } else {
                StyleCardBackground(style: look, radius: radius)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .padding(.horizontal, 4)
        .padding(.top, 6)
        .padding(.bottom, 4)
        .background(UnevenRoundedRectangle(bottomLeadingRadius: 9, bottomTrailingRadius: 9, style: .continuous).fill(.black))
        .padding(.horizontal, 5)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(red: 48 / 255, green: 52 / 255, blue: 62 / 255))
    }
}
