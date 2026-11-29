import SwiftUI

struct NotchHUDView: View {
    let windowState: NotchWindowState
    let playback: PlaybackEngine
    let library: LibraryStore
    let onOpenSpotlight: () -> Void
    let onOpenSettings: () -> Void
    let onDetachMiniPlayer: () -> Void
    let onHandleDroppedURLs: @MainActor @Sendable ([URL], String) -> Void
    let onSwipeSkip: (Bool) -> Void
    let onHoverChanged: (Bool) -> Void
    let onCollapse: () -> Void
    let onDragEntered: () -> Void
    let onDragExited: () -> Void

    @Namespace private var morphNS
    @AppStorage("nmp.notchStyle") private var notchStyle = "auto"
    @AppStorage("nmp.twoFingerSwipe") private var twoFingerSwipe = true

    var body: some View {
        VStack(spacing: 0) {
            if windowState.isExpanded || windowState.toastMessage != nil {
                expandedHUD
            } else if useNotchStyle {
                collapsedNotch
            } else {
                collapsedPill
            }
            Spacer(minLength: 0)
        }
        .frame(width: 470, alignment: .top)
        .focusEffectDisabled()
        .onChange(of: windowState.isExpanded) { _, expanded in
            if !expanded && playback.activeSubView == .video {
                playback.setSubView(.player)
            }
        }
        .onDrop(of: [.url, .fileURL, .utf8PlainText], isTargeted: Binding(
            get: { windowState.isDraggingOver },
            set: { targeted in targeted ? onDragEntered() : onDragExited() }
        )) { providers in
            handleDrop(providers: providers, folder: LibraryStore.defaultFolder)
        }
    }

    private var expandedHUD: some View {
        VStack(spacing: MagnetiteSpace.s2) {
            NotchMicroBar(
                playback: playback,
                windowState: windowState,
                onOpenSettings: onOpenSettings,
                onCollapse: onCollapse
            )
            ZStack {
                if let toastTitle = windowState.toastMessage {
                    NotchToastBanner(
                        title: toastTitle,
                        subtitle: windowState.toastSubtitle,
                        track: windowState.toastTrack,
                        onPlay: { track in
                            windowState.toastMessage = nil; windowState.toastTrack = nil; playback.play(track)
                        },
                        onEnqueueNext: { track in
                            windowState.toastMessage = nil; windowState.toastTrack = nil; library.enqueueNext(track)
                        }
                    )
                    .transition(subviewTransition)
                } else if playback.activeSubView == .lyrics {
                    NotchLyricsSubView(title: liveTrack?.title ?? "", isPro: library.isPro) {
                        withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.player) }
                    }.transition(subviewTransition)
                } else if playback.activeSubView == .video, liveTrack?.source == .youtube {
                    NotchVideoSubView(playback: playback) {
                        withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.player) }
                    }.transition(subviewTransition)
                } else if playback.activeSubView == .output {
                    NotchOutputSubView(playback: playback) {
                        withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.player) }
                    }.transition(subviewTransition)
                } else {
                    playerStage
                        .transition(subviewTransition)
                }
            }
            .opacity(windowState.isDraggingOver ? 0.25 : 1.0)
            .overlay {
                if windowState.isDraggingOver {
                    NotchDropOverlay(folders: library.folders) { providers, folder in
                        handleDrop(providers: providers, folder: folder)
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
            }
            .animation(MagnetiteMotion.subviewSlide, value: playback.activeSubView)
            .animation(MagnetiteMotion.subviewSlide, value: windowState.toastMessage != nil)
        }
        .padding(.top, MagnetiteSpace.s4)
        .padding(.horizontal, MagnetiteSpace.s5)
        .padding(.bottom, 18)
        .frame(width: 410)
        .background(NotchHUDBackground())
        .clipShape(bottomNotchShape(MagnetiteRadius.hud))
        .overlay(
            bottomNotchShape(MagnetiteRadius.hud)
                .strokeBorder(expandedRimColor, lineWidth: (windowState.isDraggingOver || windowState.toastMessage != nil) ? 1.5 : 1)
        )
        .shadow(color: .black.opacity(0.55), radius: 18, y: 8)
        .onHover(perform: onHoverChanged)
        .onExitCommand(perform: onCollapse)
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { val in
                    guard twoFingerSwipe, abs(val.translation.width) > 24 else { return }
                    onSwipeSkip(val.translation.width < 0)
                }
        )
    }

    private var playerStage: some View {
        VStack(spacing: MagnetiteSpace.s3) {
            HStack(spacing: 14) {
                NotchArtworkTile(size: 64, radius: MagnetiteRadius.art, artworkURLString: liveTrack?.artworkURLString)
                    .matchedGeometryEffect(id: "art", in: morphNS)
                VStack(alignment: .leading, spacing: 2) {
                    Text(liveTrack?.title ?? playback.externalMirrorTitle ?? "Drop a link or audio file")
                        .font(MagnetiteFont.trackTitle)
                        .foregroundStyle(MagnetiteColor.textPrimary)
                        .lineLimit(1)
                    Text(subtitleText)
                        .font(MagnetiteFont.trackArtist)
                        .foregroundStyle(MagnetiteColor.textSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                if playback.isAdPlaying && playback.canSkipAd {
                    PrimaryPillButton(title: "Skip Ad ⏭") { playback.skipYouTubeAd() }
                } else {
                    if playback.isPlaying && playback.durationSeconds == 0 && liveTrack?.source == .youtube {
                        ProgressView().controlSize(.mini).tint(MagnetiteColor.textSecondary)
                    }
                    FourBarEqualizer(isPlaying: playback.isPlaying)
                        .matchedGeometryEffect(id: "eq", in: morphNS)
                }
            }

            PrecisionPillScrub(
                elapsed: playback.elapsedSeconds,
                duration: playback.durationSeconds,
                isAd: playback.isAdPlaying,
                onSeek: { if !playback.isAdPlaying { playback.seek(to: $0) } }
            )

            HStack {
                HStack(spacing: MagnetiteSpace.s2) {
                    IconHaloButton(systemName: "backward.fill", label: "Previous Track") { onSwipeSkip(false) }
                    IconHaloButton(
                        systemName: playback.isPlaying ? "pause.fill" : "play.fill",
                        label: playback.isPlaying ? "Pause" : "Play",
                        size: 18
                    ) { playback.togglePlayPause() }
                    IconHaloButton(systemName: "forward.fill", label: "Next Track") { onSwipeSkip(true) }
                }
                Spacer()
                HStack(spacing: MagnetiteSpace.s1) {
                    if let track = liveTrack {
                        IconHaloButton(
                            systemName: track.isFavorite ? "heart.fill" : "heart",
                            label: "Favorite",
                            isActive: track.isFavorite,
                            tint: track.isFavorite ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary
                        ) { library.toggleFavorite(track) }
                    }
                    if liveTrack?.source == .youtube {
                        IconHaloButton(systemName: "play.rectangle", label: "Toggle Mini Video", tint: MagnetiteColor.textSecondary) {
                            withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.video) }
                        }
                    }
                    IconHaloButton(systemName: "quote.bubble", label: "Synced Lyrics", tint: MagnetiteColor.textSecondary) {
                        withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.lyrics) }
                    }
                    IconHaloButton(systemName: "headphones", label: "Audio Output & Tools", tint: MagnetiteColor.textSecondary) {
                        withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.output) }
                    }
                    if library.isPro {
                        IconHaloButton(systemName: "pip.enter", label: "Detach Mini Player", tint: MagnetiteColor.textSecondary) {
                            onDetachMiniPlayer()
                        }
                    }
                    IconHaloButton(systemName: "list.bullet", label: "Open Spotlight Library", tint: MagnetiteColor.textSecondary) {
                        onOpenSpotlight()
                    }
                }
            }
        }
    }
}

private extension NotchHUDView {
    var liveTrack: TrackRecord? {
        guard let current = playback.currentTrack else { return nil }
        return library.tracks.first(where: { $0.id == current.id }) ?? current
    }

    var subviewTransition: AnyTransition {
        guard !MagnetiteMotion.reduceMotion else { return .opacity }
        return .modifier(active: BlurDissolveModifier(opacity: 0, blur: 5, scale: 0.97),
                         identity: BlurDissolveModifier(opacity: 1, blur: 0, scale: 1.0))
    }

    var useNotchStyle: Bool {
        switch notchStyle {
        case "notch": return true
        case "pill": return false
        default: return windowState.hasHardwareNotch
        }
    }

    var collapsedNotch: some View {
        HStack(spacing: 10) {
            NotchArtworkTile(size: 18, radius: MagnetiteRadius.xs, artworkURLString: liveTrack?.artworkURLString)
                .matchedGeometryEffect(id: "art", in: morphNS)
            if windowState.hasHardwareNotch {
                Spacer().frame(width: 112)
            } else {
                if playback.isAdPlaying { NotchAdChip() }
                Text(liveTrack?.title ?? playback.externalMirrorTitle ?? "Notch Player")
                    .font(MagnetiteFont.rowSub)
                    .foregroundStyle(MagnetiteColor.textPrimary)
                    .lineLimit(1)
                    .frame(maxWidth: 110)
            }
            FourBarEqualizer(
                isPlaying: playback.isPlaying,
                isDimmed: playback.status == .mirroringExternal,
                tint: playback.isAdPlaying ? MagnetiteColor.warning : MagnetiteColor.textPrimary
            )
            .matchedGeometryEffect(id: "eq", in: morphNS)
        }
        .padding(.horizontal, MagnetiteSpace.s3)
        .frame(height: 32)
        .background(MagnetiteColor.notch)
        .clipShape(bottomNotchShape(MagnetiteRadius.notch))
        .overlay(
            bottomNotchShape(MagnetiteRadius.notch).strokeBorder(
                collapsedRimColor,
                lineWidth: windowState.isDraggingOver ? 1.5 : 1
            )
        )
        .contentShape(bottomNotchShape(MagnetiteRadius.notch))
        .onHover(perform: onHoverChanged)
        .onTapGesture { withAnimation(MagnetiteMotion.expand) { windowState.isExpanded = true } }
    }

    var collapsedPill: some View {
        HStack(spacing: 8) {
            NotchArtworkTile(size: 18, radius: MagnetiteRadius.xs, artworkURLString: liveTrack?.artworkURLString)
                .matchedGeometryEffect(id: "art", in: morphNS)
            if playback.isAdPlaying { NotchAdChip() }
            Text(liveTrack?.title ?? playback.externalMirrorTitle ?? "Notch Player")
                .font(MagnetiteFont.rowSub)
                .foregroundStyle(MagnetiteColor.textPrimary)
                .lineLimit(1)
            FourBarEqualizer(
                isPlaying: playback.isPlaying,
                tint: playback.isAdPlaying ? MagnetiteColor.warning : MagnetiteColor.textPrimary
            )
            .matchedGeometryEffect(id: "eq", in: morphNS)
        }
        .padding(.horizontal, MagnetiteSpace.s3)
        .frame(width: playback.isAdPlaying ? 196 : 180, height: 30)
        .background(Capsule(style: .continuous).fill(MagnetiteColor.pill))
        .overlay(
            Capsule(style: .continuous).strokeBorder(
                collapsedRimColor,
                lineWidth: windowState.isDraggingOver ? 1.5 : 1
            )
        )
        .padding(.top, 4)
        .contentShape(Capsule(style: .continuous))
        .onHover(perform: onHoverChanged)
        .onTapGesture { withAnimation(MagnetiteMotion.expand) { windowState.isExpanded = true } }
    }

    private var expandedRimColor: Color {
        if windowState.toastMessage != nil { return MagnetiteColor.success.opacity(0.60) }
        return windowState.isDraggingOver ? Color.white.opacity(0.65) : MagnetiteColor.borderRim
    }

    private var collapsedRimColor: Color {
        if windowState.isDraggingOver { return Color.white.opacity(0.65) }
        if playback.isAdPlaying { return MagnetiteColor.warning.opacity(0.55) }
        return MagnetiteColor.borderRim
    }

    var subtitleText: String {
        if case .error(let msg) = playback.status { return "Error · \(msg)" }
        if playback.isAdPlaying { return "Ad playing · resumes track next" }
        if let track = liveTrack {
            if playback.isPlaying && playback.durationSeconds == 0 && track.source == .youtube {
                return "Buffering stream · \(track.artist)"
            }
            return "\(track.artist) · \(track.source.rawValue)"
        }
        if let ext = playback.externalMirrorArtist { return "\(ext) · System Now Playing" }
        return "YouTube, Spotify, SoundCloud or Local"
    }

    func handleDrop(providers: [NSItemProvider], folder: String) -> Bool {
        NotchDropLoader.loadURLs(from: providers, folder: folder, onLoaded: onHandleDroppedURLs)
        onDragExited()
        return true
    }
}
