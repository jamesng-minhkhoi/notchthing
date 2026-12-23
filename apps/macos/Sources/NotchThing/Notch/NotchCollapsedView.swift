import SwiftUI

struct NotchCollapsedView: View {
    let windowState: NotchWindowState
    let playback: PlaybackEngine
    let pluginRuntime: PluginRuntimeCoordinator
    let liveTrack: TrackRecord?
    let isPill: Bool
    let collapsedWidth: CGFloat
    let eqStyle: String
    let equalizerTint: Color
    let resolvedTitle: String
    let morphNS: Namespace.ID
    let onExpand: () -> Void

    private var pluginSlot: CollapsedRender? {
        _ = pluginRuntime.host.renderRevision
        return pluginRuntime.host.resolveCollapsedSlots()
    }

    private var isAroundCamera: Bool { !isPill && windowState.hasHardwareNotch }

    var body: some View {
        let slot = pluginSlot
        content(slot)
            .padding(.horizontal, MagnetiteSpace.s3 + (isPill ? 0 : 7))
            // Around a real camera the notch is as wide as its two wings, never the whole panel.
            .frame(maxWidth: isAroundCamera ? nil : .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .onTapGesture(perform: onExpand)
    }

    @ViewBuilder private func content(_ slot: CollapsedRender?) -> some View {
        if isAroundCamera {
            CameraWings(gap: windowState.hardwareNotchWidth + 12) {
                ZStack { leading(slot) }
                ZStack { trailing(slot) }
            }
        } else {
            HStack(spacing: isPill ? 8 : 10) {
                leading(slot)
                if pluginRuntime.musicEnabled && playback.isAdPlaying { NotchAdChip() }
                Text(resolvedTitle)
                    .font(MagnetiteFont.rowSub)
                    .foregroundStyle(MagnetiteColor.textPrimary)
                    .lineLimit(1)
                    .frame(maxWidth: isPill ? nil : max(80, collapsedWidth - 82))
                trailing(slot)
            }
        }
    }

    @ViewBuilder private func leading(_ slot: CollapsedRender?) -> some View {
        let musicActive = pluginRuntime.musicEnabled
        if let node = slot?.left, !(musicActive && playback.isPlaying) {
            NotchNodeRenderer(node: node) { _, _ in }.lineLimit(1).layoutPriority(1)
        } else if musicActive && (isPill || playback.isPlaying || liveTrack != nil) {
            NotchArtworkTile(size: 18, radius: MagnetiteRadius.xs, artworkURLString: liveTrack?.artworkURLString)
                .matchedGeometryEffect(id: "art", in: morphNS)
        } else {
            Circle().fill(MagnetiteColor.equalizerGreen).frame(width: 6, height: 6)
        }
    }

    @ViewBuilder private func trailing(_ slot: CollapsedRender?) -> some View {
        let musicActive = pluginRuntime.musicEnabled
        if let node = slot?.right, !(musicActive && playback.isPlaying) {
            NotchNodeRenderer(node: node) { _, _ in }.lineLimit(1).layoutPriority(1)
        } else if musicActive && eqStyle != "off" {
            FourBarEqualizer(
                isPlaying: playback.isPlaying,
                isDimmed: !isPill && playback.status == .mirroringExternal,
                tint: playback.isAdPlaying ? MagnetiteColor.warning : equalizerTint
            )
            .matchedGeometryEffect(id: "eq", in: morphNS)
        } else if !isPill {
            Text("Ready").font(.system(size: 10, weight: .medium)).foregroundStyle(MagnetiteColor.textSecondary)
        }
    }
}

/// Two equal wings beside the camera, so the gap stays centered on it whatever the plugins show.
struct CameraWings: Layout {
    let gap: CGFloat
    static let maxWing: CGFloat = 110

    private func wing(_ subviews: Subviews) -> CGFloat {
        subviews.map { min(Self.maxWing, $0.sizeThatFits(.unspecified).width) }.max() ?? 0
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let height = subviews.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
        return CGSize(width: gap + wing(subviews) * 2, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let wing = wing(subviews)
        for (index, view) in subviews.enumerated() {
            let x = index == 0 ? bounds.minX : bounds.maxX
            view.place(at: CGPoint(x: x, y: bounds.midY), anchor: index == 0 ? .leading : .trailing, proposal: ProposedViewSize(width: wing, height: nil))
        }
    }
}
