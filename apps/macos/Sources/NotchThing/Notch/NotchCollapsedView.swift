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

    var body: some View {
        let pluginSlot = self.pluginSlot
        let musicActive = pluginRuntime.musicEnabled
        let musicPlaying = musicActive && playback.isPlaying
        let ear: CGFloat = isPill ? 0 : 7

        HStack(spacing: isPill ? 8 : 10) {
            if let leftNode = pluginSlot?.left, !musicPlaying {
                NotchNodeRenderer(node: leftNode) { _, _ in }
            } else if musicActive && (isPill || playback.isPlaying || liveTrack != nil) {
                NotchArtworkTile(size: 18, radius: MagnetiteRadius.xs, artworkURLString: liveTrack?.artworkURLString)
                    .matchedGeometryEffect(id: "art", in: morphNS)
            } else {
                Circle().fill(MagnetiteColor.equalizerGreen).frame(width: 6, height: 6)
            }

            if !isPill && windowState.hasHardwareNotch {
                Spacer().frame(width: 166)
            } else {
                if musicActive && playback.isAdPlaying { NotchAdChip() }
                Text(resolvedTitle)
                    .font(MagnetiteFont.rowSub)
                    .foregroundStyle(MagnetiteColor.textPrimary)
                    .lineLimit(1)
                    .frame(maxWidth: isPill ? nil : max(80, collapsedWidth - 82))
            }

            if let rightNode = pluginSlot?.right, !musicPlaying {
                NotchNodeRenderer(node: rightNode) { _, _ in }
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
        .padding(.horizontal, MagnetiteSpace.s3 + ear)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture(perform: onExpand)
    }
}
