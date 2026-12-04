import SwiftUI

/// Pro Studio OLED horizontal multi-column Overview with uniform 172pt cards, staggered blur-dissolve, and hover-lift.
struct NotchStudioWorkspaceView: View {
    let pluginRuntime: PluginRuntimeCoordinator
    let playback: PlaybackEngine
    let liveTrack: TrackRecord?
    let onSwipeSkip: (Bool) -> Void
    let onSelectPlugin: (String) -> Void

    @State private var appeared = false
    @State private var currentPage = 0
    @State private var dragOffset: CGFloat = 0

    private static let cardHeight: CGFloat = 172
    private static let cardsPerPage = 4

    private enum OverviewCardItem: Identifiable {
        case music
        case plugin(PluginManifest)

        var id: String {
            switch self {
            case .music: PluginRuntimeCoordinator.musicPluginId
            case .plugin(let manifest): manifest.id
            }
        }
    }

    var body: some View {
        let _ = pluginRuntime.host.renderRevision
        let allItems: [OverviewCardItem] = (pluginRuntime.musicEnabled ? [.music] : [])
            + pluginRuntime.host.manifests.map { .plugin($0) }

        let totalPages = max(1, (allItems.count + Self.cardsPerPage - 1) / Self.cardsPerPage)
        let safePage = min(currentPage, totalPages - 1)
        let start = safePage * Self.cardsPerPage
        let end = min(allItems.count, start + Self.cardsPerPage)
        let pageItems = start < end ? Array(allItems[start..<end]) : []

        VStack(spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                if pageItems.isEmpty {
                    StudioOLEDCard(height: 112, staggerIndex: 0, appeared: appeared) {
                        emptyStudioContent
                    }
                    .frame(maxWidth: .infinity)
                } else {
                    ForEach(Array(pageItems.enumerated()), id: \.element.id) { idx, item in
                        switch item {
                        case .music:
                            StudioOLEDCard(height: Self.cardHeight, staggerIndex: idx, appeared: appeared) {
                                musicCardContent
                            }
                            .frame(minWidth: 196, maxWidth: .infinity)
                        case .plugin(let manifest):
                            StudioOLEDCard(height: Self.cardHeight, staggerIndex: idx, appeared: appeared) {
                                pluginCardContent(manifest)
                            }
                            .frame(minWidth: 142, maxWidth: .infinity)
                        }
                    }
                }
            }
            .padding(.vertical, 4)
            .padding(.horizontal, 2)
            .offset(x: dragOffset)
            .clipped()
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 16)
                    .onChanged { val in
                        guard totalPages > 1 else { return }
                        let dx = val.translation.width
                        let atEdge = (safePage == 0 && dx > 0) || (safePage == totalPages - 1 && dx < 0)
                        dragOffset = atEdge ? dx * 0.35 : dx
                    }
                    .onEnded { val in
                        guard totalPages > 1 else { return }
                        withAnimation(MagnetiteMotion.morph) {
                            if val.translation.width < -55 && safePage < totalPages - 1 {
                                currentPage = safePage + 1
                            } else if val.translation.width > 55 && safePage > 0 {
                                currentPage = safePage - 1
                            }
                            dragOffset = 0
                        }
                    }
            )

            if totalPages > 1 {
                HStack(spacing: 10) {
                    pagerArrow(systemName: "chevron.left", label: "Previous page", disabled: safePage == 0) {
                        withAnimation(MagnetiteMotion.morph) { currentPage = max(0, safePage - 1) }
                    }
                    HStack(spacing: 6) {
                        ForEach(0..<totalPages, id: \.self) { idx in
                            Capsule(style: .continuous)
                                .fill(Color.white.opacity(idx == safePage ? 0.92 : 0.24))
                                .frame(width: idx == safePage ? 16 : 5, height: 5)
                                .accessibilityLabel("Page \(idx + 1) of \(totalPages)")
                                .accessibilityAddTraits(idx == safePage ? [.isButton, .isSelected] : .isButton)
                                .onTapGesture {
                                    withAnimation(MagnetiteMotion.morph) { currentPage = idx }
                                }
                        }
                    }
                    pagerArrow(systemName: "chevron.right", label: "Next page", disabled: safePage >= totalPages - 1) {
                        withAnimation(MagnetiteMotion.morph) { currentPage = min(totalPages - 1, safePage + 1) }
                    }
                }
                .frame(height: 20)
            }
        }
        .onChange(of: allItems.count) { _, _ in
            if currentPage >= totalPages { currentPage = max(0, totalPages - 1) }
        }
        .onAppear {
            guard !appeared else { return }
            if MagnetiteMotion.reduceMotion {
                appeared = true
            } else {
                withAnimation(MagnetiteMotion.expand) {
                    appeared = true
                }
            }
        }
    }

    private func pagerArrow(systemName: String, label: String, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(Color.white.opacity(disabled ? 0.22 : 0.78))
                .frame(width: 20, height: 20)
                .background(Color.white.opacity(disabled ? 0.04 : 0.09), in: Circle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .accessibilityLabel(label)
        .focusEffectDisabled()
    }

    private var musicCardContent: some View {
        let eqStyle = pluginRuntime.musicEqualizerStyle
        let eqTint = eqStyle == "tinted"
            ? Color(red: 103 / 255, green: 183 / 255, blue: 209 / 255)
            : MagnetiteColor.equalizerGreen
        return VStack(alignment: .leading, spacing: 10) {
            Button {
                onSelectPlugin(PluginRuntimeCoordinator.musicPluginId)
            } label: {
                HStack {
                    Text("Now Playing")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(MagnetiteColor.textPrimary)
                    Spacer()
                    if eqStyle != "off" {
                        FourBarEqualizer(isPlaying: playback.isPlaying, tint: eqTint)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .focusEffectDisabled()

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

            StudioMusicProgressBar(playback: playback)

            Spacer(minLength: 2)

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
                .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.92))
                .accessibilityLabel(playback.isPlaying ? "Pause" : "Play")
                .focusEffectDisabled()
                IconHaloButton(systemName: "forward.fill", label: "Next", size: 12) { onSwipeSkip(true) }
                Spacer()
            }
        }
    }

    private func pluginCardContent(_ manifest: PluginManifest) -> some View {
        let collapsed = pluginRuntime.host.collapsedRender(for: manifest.id)
        let accent = NotchAuraStyle.color(for: collapsed?.accentColor)
        let statusTag = NotchAuraStyle.textValue(of: collapsed?.right)

        return VStack(alignment: .leading, spacing: 8) {
            Button {
                onSelectPlugin(manifest.id)
            } label: {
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
                    } else {
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.32))
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .focusEffectDisabled()

            if let fault = pluginRuntime.host.faultInfo(pluginId: manifest.id) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(fault).font(.system(size: 10)).foregroundStyle(MagnetiteColor.textMuted).lineLimit(2)
                    Button("Reload") { pluginRuntime.host.resetFault(pluginId: manifest.id) }
                        .buttonStyle(.borderedProminent).controlSize(.mini)
                }
            } else if let node = pluginRuntime.host.renderCard(pluginId: manifest.id) {
                ViewThatFits(in: .vertical) {
                    NotchNodeRenderer(node: node) { actionId, payloadJSON in
                        pluginRuntime.host.dispatchAction(pluginId: manifest.id, actionId: actionId, payloadJSON: payloadJSON)
                    }
                    ScrollView(.vertical, showsIndicators: false) {
                        NotchNodeRenderer(node: node) { actionId, payloadJSON in
                            pluginRuntime.host.dispatchAction(pluginId: manifest.id, actionId: actionId, payloadJSON: payloadJSON)
                        }
                    }
                }
            } else {
                Text("Idle").font(.system(size: 11)).foregroundStyle(MagnetiteColor.textMuted)
            }

            Spacer(minLength: 0)
        }
    }

    private var emptyStudioContent: some View {
        VStack(spacing: 6) {
            Text("No plugins enabled")
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(MagnetiteColor.textPrimary)
            Text("Click + above to build your notch workspace.")
                .font(.system(size: 11))
                .foregroundStyle(MagnetiteColor.textMuted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Reusable Pro Studio OLED concentric card with staggered blur-dissolve entrance and specular hover-lift.
private struct StudioOLEDCard<Content: View>: View {
    let height: CGFloat
    let staggerIndex: Int
    let appeared: Bool
    @ViewBuilder let content: () -> Content
    @State private var isHovered = false

    private var baseFill: Color { Color(red: 12 / 255, green: 12 / 255, blue: 14 / 255) }
    private var hoverFill: Color { Color(red: 18 / 255, green: 18 / 255, blue: 22 / 255) }

    var body: some View {
        content()
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: height, maxHeight: height, alignment: .topLeading)
            .clipped()
            .background(isHovered ? hoverFill : baseFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.white.opacity(isHovered ? 0.22 : 0.09), lineWidth: 0.5)
            )
            .offset(y: (isHovered && !MagnetiteMotion.reduceMotion) ? -2 : 0)
            .scaleEffect(appeared ? (isHovered && !MagnetiteMotion.reduceMotion ? 1.01 : 1.0) : 0.96)
            .opacity(appeared ? 1.0 : 0.0)
            .blur(radius: appeared || MagnetiteMotion.reduceMotion ? 0 : 4)
            .animation(
                MagnetiteMotion.reduceMotion
                    ? .linear(duration: 0.1)
                    : .spring(response: 0.36, dampingFraction: 0.82).delay(Double(staggerIndex) * 0.04),
                value: appeared
            )
            .animation(
                MagnetiteMotion.reduceMotion
                    ? .easeOut(duration: 0.1)
                    : .spring(response: 0.24, dampingFraction: 0.8),
                value: isHovered
            )
            .onHover { hovering in isHovered = hovering }
    }
}

private struct StudioMusicProgressBar: View {
    let playback: PlaybackEngine

    var body: some View {
        let progress = playback.durationSeconds > 0
            ? min(1, max(0, playback.elapsedSeconds / playback.durationSeconds))
            : 0
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.12))
                Capsule()
                    .fill(MagnetiteColor.equalizerGreen)
                    .frame(width: max(4, geo.size.width * progress))
                    .shadow(color: MagnetiteColor.equalizerGreen.opacity(0.45), radius: 5)
                    .animation(.easeOut(duration: 0.25), value: progress)
            }
        }
        .frame(height: 4)
    }
}
