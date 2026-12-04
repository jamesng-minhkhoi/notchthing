import SwiftUI
import WebKit

struct WebPlayerHostView: NSViewRepresentable {
    let webView: WKWebView
    let isVideoActive: Bool
    let onDismantle: () -> Void

    func makeNSView(context: Context) -> NSView {
        let container = NSView()
        if isVideoActive { attach(webView, to: container) }
        return container
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        if isVideoActive, webView.superview !== nsView {
            attach(webView, to: nsView)
        }
    }

    static func dismantleNSView(_ nsView: NSView, coordinator: ()) {
        // Re-attach happens via NotchHUDView / setSubView(.player); ensure subview is clean
        nsView.subviews.forEach { $0.removeFromSuperview() }
    }

    private func attach(_ wv: WKWebView, to container: NSView) {
        wv.removeFromSuperview()
        wv.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(wv)
        NSLayoutConstraint.activate([
            wv.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            wv.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            wv.topAnchor.constraint(equalTo: container.topAnchor),
            wv.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
    }
}

struct NotchLyricsSubView: View {
    let title: String
    let isPro: Bool
    let onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: MagnetiteSpace.s2) {
            HStack {
                Text("Lyrics · \(title)")
                    .font(MagnetiteFont.rowSub)
                    .foregroundStyle(MagnetiteColor.textSecondary)
                Spacer()
                SoftPillButton(title: "Done", action: onDone)
            }
            Text(isPro ? "No synced lyrics found for this track yet." : "Synced lyrics are a Pro feature.")
                .font(MagnetiteFont.lyricsInactive)
                .foregroundStyle(MagnetiteColor.textSecondary)
                .padding(.vertical, MagnetiteSpace.s3)
        }
    }
}

struct NotchVideoSubView: View {
    let playback: PlaybackEngine
    let onHide: () -> Void

    var body: some View {
        VStack(spacing: MagnetiteSpace.s2) {
            ZStack(alignment: .topTrailing) {
                if let webView = playback.webView {
                    WebPlayerHostView(
                        webView: webView,
                        isVideoActive: playback.activeSubView == .video,
                        onDismantle: { playback.attachWebViewToHostPanelIfNeeded(webView) }
                    )
                    .frame(height: 185)
                    .clipShape(RoundedRectangle(cornerRadius: MagnetiteRadius.md, style: .continuous))
                    .onDisappear { playback.attachWebViewToHostPanelIfNeeded(webView) }
                } else {
                    RoundedRectangle(cornerRadius: MagnetiteRadius.md, style: .continuous)
                        .fill(Color.black)
                        .frame(height: 185)
                }
                SoftPillButton(title: "Hide Video", action: onHide)
                    .padding(8)
            }
            PrecisionPillScrub(
                elapsed: playback.elapsedSeconds,
                duration: playback.durationSeconds,
                onSeek: { playback.seek(to: $0) }
            )
        }
    }
}

struct DetachedMiniPlayerView: View {
    let playback: PlaybackEngine
    let onNext: () -> Void
    let onDock: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            NotchArtworkTile(size: 44, radius: MagnetiteRadius.md, artworkURLString: playback.currentTrack?.artworkURLString)
            VStack(alignment: .leading, spacing: 2) {
                Text(playback.currentTrack?.title ?? "Idle")
                    .font(MagnetiteFont.rowTitle)
                    .foregroundStyle(MagnetiteColor.textPrimary)
                    .lineLimit(1)
                let el = PrecisionPillScrub.formatTime(playback.elapsedSeconds)
                let dur = PrecisionPillScrub.formatTime(playback.durationSeconds)
                Text("\(el) / \(dur)")
                    .font(MagnetiteFont.timestamp)
                    .foregroundStyle(MagnetiteColor.textSecondary)
            }
            Spacer(minLength: 4)
            IconHaloButton(systemName: playback.isPlaying ? "pause.fill" : "play.fill", label: "Play or Pause", size: 13) {
                playback.togglePlayPause()
            }
            IconHaloButton(systemName: "forward.fill", label: "Next", size: 12) { onNext() }
            IconHaloButton(systemName: "pip.exit", label: "Dock to Notch", size: 12, tint: MagnetiteColor.textSecondary) {
                onDock()
            }
        }
        .padding(.horizontal, 12)
        .frame(width: 260, height: 68)
        .background(MagnetiteMotion.reduceTransparency ? MagnetiteColor.spotlightOpaque : MagnetiteColor.spotlight)
        .clipShape(RoundedRectangle(cornerRadius: MagnetiteRadius.overlay, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: MagnetiteRadius.overlay, style: .continuous)
                .strokeBorder(MagnetiteColor.borderRim, lineWidth: 1)
        )
    }
}

struct NotchPlayerStageView: View {
    let playback: PlaybackEngine
    let library: LibraryStore
    let liveTrack: TrackRecord?
    let title: String
    let subtitle: String
    let eqStyle: String
    let equalizerTint: Color
    let twoFingerSwipe: Bool
    let morphNS: Namespace.ID
    let onSwipeSkip: (Bool) -> Void
    let onDetachMiniPlayer: () -> Void
    let onOpenSpotlight: () -> Void

    var body: some View {
        VStack(spacing: MagnetiteSpace.s3) {
            HStack(spacing: 14) {
                NotchArtworkTile(size: 64, radius: MagnetiteRadius.art, artworkURLString: liveTrack?.artworkURLString)
                    .matchedGeometryEffect(id: "art", in: morphNS)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(MagnetiteFont.trackTitle)
                        .foregroundStyle(MagnetiteColor.textPrimary)
                        .lineLimit(1)
                    Text(subtitle)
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
                    if eqStyle != "off" {
                        FourBarEqualizer(isPlaying: playback.isPlaying, tint: equalizerTint)
                            .matchedGeometryEffect(id: "eq", in: morphNS)
                    }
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
                NotchPlayerAuxControls(
                    playback: playback,
                    library: library,
                    liveTrack: liveTrack,
                    onDetachMiniPlayer: onDetachMiniPlayer,
                    onOpenSpotlight: onOpenSpotlight
                )
            }
        }
        .contentShape(Rectangle())
        .trackpadSwipe(enabled: twoFingerSwipe) { dx in skipIfSwiped(dx) }
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { val in skipIfSwiped(val.translation.width) }
        )
    }

    /// One track skip per gesture once the swipe passes 24pt.
    private func skipIfSwiped(_ dx: CGFloat) {
        guard twoFingerSwipe, abs(dx) > 24 else { return }
        onSwipeSkip(dx < 0)
    }
}

struct NotchPlayerAuxControls: View {
    let playback: PlaybackEngine
    let library: LibraryStore
    let liveTrack: TrackRecord?
    let onDetachMiniPlayer: () -> Void
    let onOpenSpotlight: () -> Void

    var body: some View {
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
