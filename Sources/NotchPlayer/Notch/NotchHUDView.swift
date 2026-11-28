import SwiftUI

struct NotchHUDView: View {
    let windowState: NotchWindowState
    let playback: PlaybackEngine
    let library: LibraryStore
    let onOpenSpotlight: () -> Void
    let onDetachMiniPlayer: () -> Void
    let onHandleDroppedURLs: @MainActor @Sendable ([URL], String) -> Void
    let onSwipeSkip: (Bool) -> Void
    let onHoverChanged: (Bool) -> Void
    let onDragEntered: () -> Void
    let onDragExited: () -> Void

    @Namespace private var morphNS
    @State private var showOutputPopover = false
    @State private var lastSwipeX: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            if let toastTitle = windowState.toastMessage {
                NotchToastBanner(title: toastTitle, subtitle: windowState.toastSubtitle)
            } else if windowState.showFolderHold {
                NotchFolderHoldBar(folders: library.folders) { providers, folder in
                    handleDrop(providers: providers, folder: folder)
                }
            } else if windowState.isExpanded {
                expandedHUD
            } else if windowState.hasHardwareNotch {
                collapsedNotch
            } else {
                collapsedPill
            }
            if let webView = playback.webView, playback.activeSubView != .video {
                // Keep WKWebView attached to live NSWindow so WebKit plays background audio
                WebPlayerHostView(webView: webView)
                    .frame(width: 1, height: 1)
                    .opacity(0.001)
                    .allowsHitTesting(false)
            }
            Spacer(minLength: 0)
        }
        .frame(width: 410, alignment: .top)
        .onHover(perform: onHoverChanged)
        .onDrop(of: [.url, .fileURL, .utf8PlainText], isTargeted: Binding(
            get: { windowState.isDraggingOver },
            set: { targeted in targeted ? onDragEntered() : onDragExited() }
        )) { providers in
            handleDrop(providers: providers, folder: LibraryStore.defaultFolder)
        }
    }

    private var collapsedNotch: some View {
        HStack(spacing: 12) {
            NotchArtworkTile(size: 18, radius: MagnetiteRadius.xs)
                .matchedGeometryEffect(id: "art", in: morphNS)
            Spacer().frame(width: 112)
            FourBarEqualizer(isPlaying: playback.isPlaying, isDimmed: playback.status == .mirroringExternal)
                .matchedGeometryEffect(id: "eq", in: morphNS)
        }
        .padding(.horizontal, MagnetiteSpace.s3)
        .frame(height: 32)
        .background(MagnetiteColor.notch)
        .clipShape(bottomNotchShape(MagnetiteRadius.notch))
        .onTapGesture { withAnimation(MagnetiteMotion.expand) { windowState.isExpanded = true } }
    }

    private var collapsedPill: some View {
        HStack(spacing: 10) {
            NotchArtworkTile(size: 18, radius: MagnetiteRadius.xs)
                .matchedGeometryEffect(id: "art", in: morphNS)
            Text(playback.currentTrack?.title ?? playback.externalMirrorTitle ?? "Notch Player")
                .font(MagnetiteFont.rowSub)
                .foregroundStyle(MagnetiteColor.textPrimary)
                .lineLimit(1)
            FourBarEqualizer(isPlaying: playback.isPlaying)
                .matchedGeometryEffect(id: "eq", in: morphNS)
        }
        .padding(.horizontal, MagnetiteSpace.s3)
        .frame(width: 180, height: 30)
        .background(Capsule(style: .continuous).fill(MagnetiteColor.pill))
        .overlay(Capsule(style: .continuous).strokeBorder(MagnetiteColor.borderRim, lineWidth: 0.5))
        .padding(.top, 4)
        .onTapGesture { withAnimation(MagnetiteMotion.expand) { windowState.isExpanded = true } }
    }

    private var expandedHUD: some View {
        VStack(spacing: MagnetiteSpace.s3) {
            if playback.activeSubView == .lyrics {
                NotchLyricsSubView(title: playback.currentTrack?.title ?? "", isPro: library.isPro) {
                    withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.player) }
                }
                .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
            } else if playback.activeSubView == .video, playback.currentTrack?.source == .youtube {
                NotchVideoSubView(playback: playback) {
                    withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.player) }
                }
                .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
            } else {
                playerStage
            }
        }
        .padding(.top, MagnetiteSpace.s4)
        .padding(.horizontal, MagnetiteSpace.s5)
        .padding(.bottom, 18)
        .frame(width: 410)
        .background(NotchHUDBackground())
        .clipShape(bottomNotchShape(MagnetiteRadius.hud))
        .overlay(
            bottomNotchShape(MagnetiteRadius.hud)
                .strokeBorder(MagnetiteColor.borderRim, lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.85), radius: 24, y: 12)
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { val in
                    if abs(val.translation.width) > 24 && abs(val.translation.width - lastSwipeX) > 20 {
                        lastSwipeX = val.translation.width
                        onSwipeSkip(val.translation.width < 0)
                    }
                }
        )
    }

    private var playerStage: some View {
        VStack(spacing: MagnetiteSpace.s3) {
            HStack(spacing: 14) {
                NotchArtworkTile(size: 64, radius: MagnetiteRadius.art)
                    .matchedGeometryEffect(id: "art", in: morphNS)
                VStack(alignment: .leading, spacing: 2) {
                    Text(playback.currentTrack?.title ?? playback.externalMirrorTitle ?? "Drop a link or audio file")
                        .font(MagnetiteFont.trackTitle)
                        .foregroundStyle(MagnetiteColor.textPrimary)
                        .lineLimit(1)
                    Text(subtitleText)
                        .font(MagnetiteFont.trackArtist)
                        .foregroundStyle(MagnetiteColor.textSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                FourBarEqualizer(isPlaying: playback.isPlaying)
                    .matchedGeometryEffect(id: "eq", in: morphNS)
            }

            PrecisionPillScrub(
                elapsed: playback.elapsedSeconds,
                duration: playback.durationSeconds,
                onSeek: { playback.seek(to: $0) }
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
                    if let track = playback.currentTrack {
                        IconHaloButton(
                            systemName: track.isFavorite ? "heart.fill" : "heart",
                            label: "Favorite",
                            isActive: track.isFavorite,
                            tint: track.isFavorite ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary
                        ) { library.toggleFavorite(track) }
                    }
                    if playback.currentTrack?.source == .youtube {
                        IconHaloButton(systemName: "play.rectangle", label: "Toggle Mini Video", tint: MagnetiteColor.textSecondary) {
                            withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.video) }
                        }
                    }
                    IconHaloButton(systemName: "quote.bubble", label: "Synced Lyrics", tint: MagnetiteColor.textSecondary) {
                        withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.lyrics) }
                    }
                    IconHaloButton(systemName: "headphones", label: "Audio Output & Tools", tint: MagnetiteColor.textSecondary) {
                        showOutputPopover.toggle()
                    }
                    .popover(isPresented: $showOutputPopover, arrowEdge: .bottom) {
                        NotchOutputToolsPopover(playback: playback)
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

    private var subtitleText: String {
        if let track = playback.currentTrack { return "\(track.artist) · \(track.source.rawValue)" }
        if let ext = playback.externalMirrorArtist { return "\(ext) · System Now Playing" }
        return "YouTube, Spotify, SoundCloud or Local"
    }

    private func handleDrop(providers: [NSItemProvider], folder: String) -> Bool {
        NotchDropLoader.loadURLs(from: providers, folder: folder, onLoaded: onHandleDroppedURLs)
        onDragExited()
        return true
    }
}
