import AppKit
import SwiftUI
import UniformTypeIdentifiers

func bottomNotchShape(_ radius: CGFloat) -> UnevenRoundedRectangle {
    UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius, style: .continuous)
}

struct NotchEarShape: Shape {
    var topEarRadius: CGFloat
    var bottomRadius: CGFloat
    var closeTop: Bool = true
    var inset: CGFloat = 0

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(topEarRadius, bottomRadius) }
        set { topEarRadius = newValue.first; bottomRadius = newValue.second }
    }

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height - inset
        let ear = min(topEarRadius, w * 0.25, h * 0.45)
        let br = min(bottomRadius, (w - ear * 2) * 0.5, max(0, h - ear))
        let lx = ear + inset
        let rx = w - ear - inset

        var path = Path()
        if ear > 0 {
            path.move(to: CGPoint(x: inset, y: 0))
            path.addCurve(
                to: CGPoint(x: lx, y: ear),
                control1: CGPoint(x: inset + ear * 0.62, y: 0),
                control2: CGPoint(x: lx, y: ear * 0.35)
            )
        } else {
            path.move(to: CGPoint(x: lx, y: 0))
        }

        path.addLine(to: CGPoint(x: lx, y: h - br))
        path.addCurve(
            to: CGPoint(x: lx + br, y: h),
            control1: CGPoint(x: lx, y: h - br * 0.42),
            control2: CGPoint(x: lx + br * 0.42, y: h)
        )
        path.addLine(to: CGPoint(x: rx - br, y: h))
        path.addCurve(
            to: CGPoint(x: rx, y: h - br),
            control1: CGPoint(x: rx - br * 0.42, y: h),
            control2: CGPoint(x: rx, y: h - br * 0.42)
        )

        if ear > 0 {
            path.addLine(to: CGPoint(x: rx, y: ear))
            path.addCurve(
                to: CGPoint(x: w - inset, y: 0),
                control1: CGPoint(x: rx, y: ear * 0.35),
                control2: CGPoint(x: w - inset - ear * 0.62, y: 0)
            )
        } else {
            path.addLine(to: CGPoint(x: rx, y: 0))
        }

        if closeTop { path.closeSubpath() }
        return path
    }
}

struct NotchAdChip: View {
    var body: some View {
        Text("AD")
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(MagnetiteColor.warning)
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .background(Capsule(style: .continuous).fill(MagnetiteColor.warning.opacity(0.16)))
    }
}

/// Covers the page while something is dragged over the notch, and says where it will go.
struct NotchDropOverlay: View {
    let folders: [FolderRecord]
    var musicEnabled: Bool = true
    var plugins: [PluginManifest] = []
    /// A pill takes over targeting from the notch behind it, so both are reported.
    let onTargeted: (String, Bool) -> Void
    let onDropProviders: ([NSItemProvider], DropDestination) -> Bool

    @State private var targeted: String?

    var body: some View {
        VStack(spacing: 10) {
            Text(canDrop ? "Drop to save" : "Nothing here takes drops")
                .font(MagnetiteFont.rowTitle)
                .foregroundStyle(MagnetiteColor.textPrimary)
            Text(explanation)
                .font(MagnetiteFont.rowSub)
                .foregroundStyle(MagnetiteColor.textSecondary)
                .lineLimit(1)
            HStack(spacing: MagnetiteSpace.s2) {
                if musicEnabled {
                    pill(LibraryStore.defaultFolder, .folder(LibraryStore.defaultFolder))
                    ForEach(folders.prefix(3)) { pill($0.name, .folder($0.name)) }
                    if !plugins.isEmpty {
                        Rectangle().fill(Color.white.opacity(0.16)).frame(width: 1, height: 16)
                    }
                }
                ForEach(plugins.prefix(2), id: \.id) { pill($0.shortName, .plugin($0.id)) }
            }
            .padding(.top, 4)
        }
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, minHeight: 118, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: MagnetiteRadius.md, style: .continuous)
                .fill(Color.white.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: MagnetiteRadius.md, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.22), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                )
        )
    }

    private var canDrop: Bool { musicEnabled || !plugins.isEmpty }

    private var explanation: String {
        let rest = plugins.first?.takesLinksOrFiles == false ? "text" : "everything else"
        return switch (musicEnabled, plugins.first?.shortName) {
        case (true, let name?): "Songs go to your library, \(rest) to \(name)."
        case (true, nil): "Songs go to your library."
        case (false, let name?): rest == "text" ? "Text goes to \(name)." : "Goes to \(name)."
        case (false, nil): "Turn on a plugin that keeps files in Settings."
        }
    }

    private func pill(_ name: String, _ destination: DropDestination) -> some View {
        let id = "\(destination)"
        return SoftPillButton(title: name, isSelected: targeted == id) {}
            .lineLimit(1)
            .onDrop(of: NotchDropLoader.supportedUTTypes, isTargeted: Binding(
                get: { targeted == id },
                set: { isOver in
                    if isOver { targeted = id } else if targeted == id { targeted = nil }
                    onTargeted(id, isOver)
                }
            )) { onDropProviders($0, destination) }
    }
}

/// The way back from a Music sub page. On the player itself it only marks an ad.
struct NotchMicroBar: View {
    @Environment(\.notchStyle) private var look
    let playback: PlaybackEngine

    var body: some View {
        HStack(spacing: 6) {
            if playback.activeSubView != .player {
                Button {
                    withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.player) }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "chevron.left").font(.system(size: 9, weight: .semibold))
                        Text("Player").font(MagnetiteFont.caption.weight(.medium))
                    }
                    .foregroundStyle(look.ink)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule(style: .continuous).fill(look.wash(0.08)))
                }
                .buttonStyle(.plain)
            } else {
                Text(playback.currentTrack?.source.rawValue ?? "NotchThing")
                    .font(MagnetiteFont.caption)
                    .foregroundStyle(look.sub)
                if playback.isAdPlaying {
                    Text("· Ad Playing")
                        .font(MagnetiteFont.caption.weight(.medium))
                        .foregroundStyle(look.warning)
                }
            }
            Spacer()
        }
    }
}

struct NotchHUDBackground: View {
    var surfaceMaterial: String = NotchSettingsDefaults.surfaceMaterial

    var body: some View {
        if surfaceMaterial == "oled" {
            Color.black
        } else if MagnetiteMotion.reduceTransparency {
            LinearGradient(
                colors: [MagnetiteColor.hudTopOpaque, MagnetiteColor.hudBottomOpaque],
                startPoint: .top,
                endPoint: .bottom
            )
        } else {
            ZStack {
                VisualEffectBackdrop(
                    material: surfaceMaterial == "frosted" ? .popover : .hudWindow,
                    cornerRadius: MagnetiteRadius.hud
                )
                LinearGradient(
                    colors: surfaceMaterial == "frosted"
                        ? [Color(red: 28 / 255, green: 30 / 255, blue: 38 / 255).opacity(0.68), Color(red: 18 / 255, green: 20 / 255, blue: 26 / 255).opacity(0.72)]
                        : [MagnetiteColor.hudTop, MagnetiteColor.hudBottom],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
    }
}
