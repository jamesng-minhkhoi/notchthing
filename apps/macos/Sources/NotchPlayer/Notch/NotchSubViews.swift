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
        .background(MagnetiteColor.spotlight)
        .clipShape(RoundedRectangle(cornerRadius: MagnetiteRadius.overlay, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: MagnetiteRadius.overlay, style: .continuous)
                .strokeBorder(MagnetiteColor.borderRim, lineWidth: 1)
        )
    }
}
