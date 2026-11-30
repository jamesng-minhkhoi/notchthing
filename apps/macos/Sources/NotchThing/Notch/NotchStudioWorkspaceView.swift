import SwiftUI

/// Pro Studio OLED horizontal multi-column workspace (concentric 16pt #0C0C0E cards inside #000000 notch tray).
struct NotchStudioWorkspaceView: View {
    let pluginRuntime: PluginRuntimeCoordinator
    let playback: PlaybackEngine
    let liveTrack: TrackRecord?
    let onSwipeSkip: (Bool) -> Void
    let onOpenPluginStore: () -> Void
    let onCollapse: () -> Void

    private static let cardFill = Color(red: 12 / 255, green: 12 / 255, blue: 14 / 255)
    private static let cardStroke = Color.white.opacity(0.09)

    var body: some View {
        let _ = pluginRuntime.host.renderRevision
        let maxPluginCols = pluginRuntime.musicEnabled ? 3 : 4
        let visiblePlugins = Array(pluginRuntime.host.manifests.prefix(maxPluginCols))

        VStack(spacing: 8) {
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Circle().fill(MagnetiteColor.equalizerGreen).frame(width: 6, height: 6)
                    Text("NotchThing")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(MagnetiteColor.textPrimary)
                    Text("⌥N")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(MagnetiteColor.textMuted)
                }
                Spacer()
                Button(action: onOpenPluginStore) {
                    Label("Plugins", systemImage: "plus")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(MagnetiteColor.textSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.white.opacity(0.08), in: Capsule())
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()

                Button(action: onCollapse) {
                    Image(systemName: "xmark")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(MagnetiteColor.textSecondary)
                        .frame(width: 20, height: 20)
                        .background(Color.white.opacity(0.08), in: Circle())
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
            }
            .padding(.horizontal, 2)

            HStack(alignment: .top, spacing: 8) {
                if pluginRuntime.musicEnabled {
                    musicStudioCard
                        .frame(minWidth: 200, maxWidth: .infinity, minHeight: 168, alignment: .topLeading)
                }
                ForEach(visiblePlugins) { manifest in
                    pluginStudioCard(manifest)
                        .frame(minWidth: 145, maxWidth: .infinity, minHeight: 168, alignment: .topLeading)
                }
                if !pluginRuntime.musicEnabled && visiblePlugins.isEmpty {
                    emptyStudioCard
                }
            }
        }
    }

    private var musicStudioCard: some View {
        let progress = playback.durationSeconds > 0
            ? min(1, max(0, playback.elapsedSeconds / playback.durationSeconds))
            : 0
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Now Playing")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(MagnetiteColor.textPrimary)
                Spacer()
                FourBarEqualizer(isPlaying: playback.isPlaying, tint: MagnetiteColor.equalizerGreen)
            }

            HStack(spacing: 9) {
                NotchArtworkTile(size: 40, radius: 9, artworkURLString: liveTrack?.artworkURLString)
                VStack(alignment: .leading, spacing: 2) {
                    Text(liveTrack?.title ?? playback.externalMirrorTitle ?? "Drop a track")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(MagnetiteColor.textPrimary)
                        .lineLimit(1)
                    Text(liveTrack?.artist ?? playback.externalMirrorArtist ?? "YouTube · Spotify · Local")
                        .font(.system(size: 10.5))
                        .foregroundStyle(MagnetiteColor.textSecondary)
                        .lineLimit(1)
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.12))
                    Capsule()
                        .fill(MagnetiteColor.equalizerGreen)
                        .frame(width: max(4, geo.size.width * progress))
                        .shadow(color: MagnetiteColor.equalizerGreen.opacity(0.45), radius: 5)
                }
            }
            .frame(height: 4)

            Spacer(minLength: 4)

            HStack(spacing: 10) {
                Spacer()
                IconHaloButton(systemName: "backward.fill", label: "Previous", size: 12) { onSwipeSkip(false) }
                Button {
                    playback.togglePlayPause()
                } label: {
                    Image(systemName: playback.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.black)
                        .frame(width: 28, height: 28)
                        .background(Color.white, in: Circle())
                }
                .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.94))
                .focusEffectDisabled()
                IconHaloButton(systemName: "forward.fill", label: "Next", size: 12) { onSwipeSkip(true) }
                Spacer()
            }
        }
        .padding(12)
        .background(Self.cardFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Self.cardStroke, lineWidth: 0.5))
    }

    private func pluginStudioCard(_ manifest: PluginManifest) -> some View {
        let collapsed = pluginRuntime.host.collapsedRender(for: manifest.id)
        let accent = NotchAuraStyle.color(for: collapsed?.accentColor)
        let statusTag = NotchAuraStyle.textValue(of: collapsed?.right)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Text(manifest.shortName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(MagnetiteColor.textPrimary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if let tag = statusTag {
                    Text(tag)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(accent)
                        .lineLimit(1)
                }
            }

            if let fault = pluginRuntime.host.faultInfo(pluginId: manifest.id) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(fault).font(.system(size: 10)).foregroundStyle(MagnetiteColor.textMuted).lineLimit(2)
                    Button("Reload") { pluginRuntime.host.resetFault(pluginId: manifest.id) }
                        .buttonStyle(.borderedProminent).controlSize(.mini)
                }
            } else if manifest.id == "com.notchthing.file-shelf" {
                NotchFileShelfView(store: pluginRuntime.fileShelf) {
                    pluginRuntime.host.dispatchAction(pluginId: manifest.id, actionId: "clear_all")
                }
            } else if let node = pluginRuntime.host.renderExpanded(pluginId: manifest.id) {
                NotchNodeRenderer(node: node) { actionId, payloadJSON in
                    pluginRuntime.host.dispatchAction(pluginId: manifest.id, actionId: actionId, payloadJSON: payloadJSON)
                }
            } else {
                Text("Idle").font(.system(size: 11)).foregroundStyle(MagnetiteColor.textMuted)
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Self.cardFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Self.cardStroke, lineWidth: 0.5))
    }

    private var emptyStudioCard: some View {
        VStack(spacing: 6) {
            Text("No plugins enabled")
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(MagnetiteColor.textPrimary)
            Text("Click + Plugins above to build your notch workspace.")
                .font(.system(size: 11))
                .foregroundStyle(MagnetiteColor.textMuted)
        }
        .frame(maxWidth: .infinity, minHeight: 110)
        .background(Self.cardFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Self.cardStroke, lineWidth: 0.5))
    }
}
