import SwiftUI

/// Pro Studio OLED horizontal multi-column Overview with uniform 172pt cards, staggered blur-dissolve, and hover-lift.
struct NotchStudioWorkspaceView: View {
    let pluginRuntime: PluginRuntimeCoordinator
    let playback: PlaybackEngine
    let look: NotchStyle
    let liveTrack: TrackRecord?
    let swipeEnabled: Bool
    let onSwipeSkip: (Bool) -> Void
    let onSelectPlugin: (String) -> Void

    @State private var appeared = false
    @State private var currentPage = 0
    @State private var dragOffset: CGFloat = 0
    @State private var pageWidth: CGFloat = 0

    private static let cardHeight: CGFloat = 172
    private static let cardsPerPage = 4
    private static let pageGap: CGFloat = 8
    private static let commitDistance: CGFloat = 55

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
        let reduceMotion = MagnetiteMotion.reduceMotion

        VStack(spacing: 8) {
            ZStack(alignment: .top) {
                // Render current + adjacent pages so the neighbour slides in under the fingers.
                ForEach(max(0, safePage - 1)...min(totalPages - 1, safePage + 1), id: \.self) { page in
                    let isCurrent = page == safePage
                    pageRow(Array(allItems.dropFirst(page * Self.cardsPerPage).prefix(Self.cardsPerPage)))
                        .offset(x: reduceMotion ? 0 : CGFloat(page - safePage) * (pageWidth + Self.pageGap) + dragOffset)
                        .opacity(reduceMotion && !isCurrent ? 0 : 1)
                        .allowsHitTesting(isCurrent)
                        .accessibilityHidden(!isCurrent)
                }
            }
            .background(GeometryReader { geo in
                Color.clear
                    .onAppear { pageWidth = geo.size.width }
                    .onChange(of: geo.size.width) { _, width in pageWidth = width }
            })
            .coordinateSpace(.named(StyleCard.space))
            .clipped()
            .contentShape(Rectangle())
            .trackpadSwipe(
                enabled: swipeEnabled && totalPages > 1,
                onChange: { dx in followSwipe(dx, page: safePage, totalPages: totalPages) },
                onEnd: { dx in commitSwipe(dx, page: safePage, totalPages: totalPages) }
            )
            .simultaneousGesture(
                DragGesture(minimumDistance: 16)
                    .onChanged { val in
                        guard swipeEnabled, totalPages > 1 else { return }
                        followSwipe(val.translation.width, page: safePage, totalPages: totalPages)
                    }
                    .onEnded { val in
                        guard swipeEnabled, totalPages > 1 else { return }
                        commitSwipe(val.translation.width, page: safePage, totalPages: totalPages)
                    }
            )

            if totalPages > 1 {
                HStack(spacing: 0) {
                    ForEach(0..<totalPages, id: \.self) { idx in
                        Button {
                            withAnimation(MagnetiteMotion.morph) { currentPage = idx }
                        } label: {
                            Capsule(style: .continuous)
                                .fill(idx == safePage ? look.shellAccent.opacity(0.92) : Color.white.opacity(0.24))
                                .frame(width: idx == safePage ? 16 : 5, height: 5)
                                .padding(.horizontal, 3)
                                .frame(height: 20)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .focusEffectDisabled()
                        .accessibilityLabel("Page \(idx + 1) of \(totalPages)")
                        .accessibilityAddTraits(idx == safePage ? .isSelected : [])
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

    @ViewBuilder
    private func pageRow(_ pageItems: [OverviewCardItem]) -> some View {
        HStack(alignment: .top, spacing: 8) {
            if pageItems.isEmpty {
                StudioOLEDCard(look: look, height: 112, staggerIndex: 0, appeared: appeared) {
                    emptyStudioContent
                }
                .frame(maxWidth: .infinity)
            } else {
                ForEach(Array(pageItems.enumerated()), id: \.element.id) { idx, item in
                    switch item {
                    case .music:
                        StudioOLEDCard(look: look, height: Self.cardHeight, staggerIndex: idx, appeared: appeared) {
                            musicCardContent
                        }
                        .frame(minWidth: 196, maxWidth: .infinity)
                    case .plugin(let manifest):
                        StudioOLEDCard(look: look, height: Self.cardHeight, staggerIndex: idx, appeared: appeared) {
                            pluginCardContent(manifest)
                        }
                        .frame(minWidth: 142, maxWidth: .infinity)
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 2)
    }

    /// Cards track the fingers 1:1, rubber-banding (x0.35) past the first/last page.
    private func followSwipe(_ dx: CGFloat, page: Int, totalPages: Int) {
        guard !MagnetiteMotion.reduceMotion else { return }
        let atEdge = (page == 0 && dx > 0) || (page == totalPages - 1 && dx < 0)
        dragOffset = atEdge ? dx * 0.35 : dx
    }

    /// Past 55pt the pager settles on the neighbour page; otherwise it springs back.
    private func commitSwipe(_ dx: CGFloat, page: Int, totalPages: Int) {
        withAnimation(MagnetiteMotion.morph) {
            if dx < -Self.commitDistance && page < totalPages - 1 {
                currentPage = page + 1
            } else if dx > Self.commitDistance && page > 0 {
                currentPage = page - 1
            }
            dragOffset = 0
        }
    }

    private var musicCardContent: some View {
        let eqStyle = pluginRuntime.musicEqualizerStyle
        let eqTint = look.isStandard ? NotchSettingsDefaults.equalizerTint(for: eqStyle) : look.accent
        return VStack(alignment: .leading, spacing: 10) {
            Button {
                onSelectPlugin(PluginRuntimeCoordinator.musicPluginId)
            } label: {
                HStack {
                    Text("Now Playing")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(look.ink)
                    Spacer()
                    if eqStyle != "off" {
                        FourBarEqualizer(isPlaying: playback.showsPause, tint: eqTint)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .focusEffectDisabled()

            HStack(spacing: 9) {
                NowPlayingArtwork(playback: playback, track: liveTrack, size: 40, radius: 9)
                VStack(alignment: .leading, spacing: 2) {
                    Text(playback.externalMirrorTitle ?? liveTrack?.title ?? "Drop a song")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(look.ink)
                        .lineLimit(1)
                    Text(playback.errorMessage ?? playback.externalSubtitle ?? liveTrack?.artist ?? "YouTube · Spotify · Local")
                        .font(.system(size: 10.5))
                        .foregroundStyle(look.sub)
                        .lineLimit(1)
                }
            }

            if !playback.isMirroring { StudioMusicProgressBar(playback: playback, look: look) }

            Spacer(minLength: 2)

            HStack(spacing: 10) {
                Spacer()
                IconHaloButton(systemName: "backward.fill", label: "Previous", size: 12) { onSwipeSkip(false) }
                Button {
                    playback.togglePlayPause()
                } label: {
                    Image(systemName: playback.showsPause ? "pause.fill" : "play.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(look.onInk)
                        .frame(width: 28, height: 28)
                        .background(look.isStandard ? Color.white : look.ink, in: Circle())
                }
                .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.92))
                .accessibilityLabel(playback.showsPause ? "Pause" : "Play")
                .focusEffectDisabled()
                IconHaloButton(systemName: "forward.fill", label: "Next", size: 12) { onSwipeSkip(true) }
                Spacer()
            }
        }
    }

    private func pluginCardContent(_ manifest: PluginManifest) -> some View {
        let collapsed = pluginRuntime.host.collapsedRender(for: manifest.id)
        let accent = look.isStandard ? NotchAuraStyle.color(for: collapsed?.accentColor) : look.ink
        // Taps morph; background updates deliberately do not animate the HUD.
        let dispatch: (String, String?) -> Void = { actionId, payloadJSON in
            withAnimation(MagnetiteMotion.sequoiaSilk) {
                pluginRuntime.host.dispatchAction(pluginId: manifest.id, actionId: actionId, payloadJSON: payloadJSON)
            }
        }
        let card = pluginRuntime.host.renderCard(pluginId: manifest.id)
        let closedText = NotchAuraStyle.textValue(of: collapsed?.right)
        // The header doesn't repeat what the card below already says.
        let statusTag = closedText.flatMap { NotchAuraStyle.shows($0, in: card) ? nil : $0 }

        return VStack(alignment: .leading, spacing: 8) {
            Button {
                onSelectPlugin(manifest.id)
            } label: {
                HStack(spacing: 5) {
                    Text(manifest.shortName)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(look.ink)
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
                            .foregroundStyle(look.text(0.32))
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .focusEffectDisabled()

            if let node = card {
                ViewThatFits(in: .vertical) {
                    NotchNodeRenderer(node: node, onAction: dispatch).frame(maxWidth: .infinity, alignment: rootAlignment(node))
                    ScrollView(.vertical, showsIndicators: false) {
                        NotchNodeRenderer(node: node, onAction: dispatch)
                    }
                }
            } else if let fault = pluginRuntime.host.faultInfo(pluginId: manifest.id, card: true) {
                PluginFaultView(detail: fault, onReload: { pluginRuntime.host.resetFault(pluginId: manifest.id) })
            } else {
                Text("Idle").font(.system(size: 11)).foregroundStyle(look.sub)
            }

            Spacer(minLength: 0)
        }
    }

    /// A card whose content is centered sits in the middle of the card, not at its leading edge.
    private func rootAlignment(_ node: NotchNode) -> Alignment {
        if case .vstack(_, "center", _, _, _) = node { return .center }
        return .leading
    }

    private var emptyStudioContent: some View {
        VStack(spacing: 6) {
            Text("No plugins enabled")
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(look.ink)
            Text("Click + above to build your notch workspace.")
                .font(.system(size: 11))
                .foregroundStyle(look.sub)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Reusable Pro Studio OLED concentric card with staggered blur-dissolve entrance and specular hover-lift.
private struct StudioOLEDCard<Content: View>: View {
    let look: NotchStyle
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
            .styledContent(look)
            .background {
                if look.isStandard { isHovered ? hoverFill : baseFill } else { StyleCardBackground(style: look, isHovered: isHovered) }
            }
            .clipShape(RoundedRectangle(cornerRadius: look.radius, style: .continuous))
            .overlay {
                if look.isStandard {
                    RoundedRectangle(cornerRadius: look.radius, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.09), lineWidth: 0.5)
                }
            }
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
    let look: NotchStyle

    var body: some View {
        let progress = playback.durationSeconds > 0
            ? min(1, max(0, playback.elapsedSeconds / playback.durationSeconds))
            : 0
        Group {
            if look.isStandard {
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
            } else {
                StyleGaugeBar(fraction: progress, fill: look.accent, track: look.track(0.12))
            }
        }
        .frame(height: 4)
    }
}
