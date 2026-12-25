#if APPSTORE
import AppKit
import SwiftUI
import WebKit

/// How the App Store edition plays the web. YouTube, SoundCloud and Spotify each play in their own player, in a
/// window that is on screen for as long as they play: closing it pauses, and playing again brings it back.
extension PlaybackEngine {
    static let playerSize = NSSize(width: 360, height: 203)
    static let playerInset: CGFloat = 10
    static let playerControlsHeight: CGFloat = 54

    func playYouTubeEmbed(_ track: TrackRecord, startAt: Double = 0) {
        let origin = YouTubePage.origin()
        guard let url = URL(string: track.urlString), let videoID = DropParser.youtubeVideoID(from: url),
              let html = YouTubePage.html(
                  videoID: videoID, origin: origin, startAt: startAt >= 2 ? startAt : 0, rate: playbackSpeed, token: playbackGeneration
              ) else {
            markError("Invalid YouTube ID")
            return
        }
        ensureWebView().loadHTMLString(html, baseURL: URL(string: origin))
        markPlaying()
    }

    static let pollScript = """
    (function(){
      var v=\(mediaJS);
      if(!v) return null;
      return {t:v.currentTime||0, d:v.duration||0, p:v.paused, m:v.muted, rs:v.readyState, e:v.ntError||''};
    })();
    """

    func prepareWeb(_ config: WKWebViewConfiguration) {}

    func finishWeb(_ webView: WKWebView, delegate: WebPlaybackDelegate) {
        webView.uiDelegate = delegate
        webView.configuration.userContentController.add(delegate, name: "ntPlayer")
    }

    /// YouTube picks its own quality, and skipping an ad is done in its player.
    func applyYouTubeQualityCap(forVideoVisible: Bool) {}
    func skipYouTubeAd() {}

    /// The only place web players are put on screen, so nothing can play unseen.
    func attachWebViewToHostPanelIfNeeded(_ webView: WKWebView) {
        let panel = webHostPanel ?? makePlayerPanel()
        webHostPanel = panel
        if webView.superview !== panel.contentView {
            webView.removeFromSuperview()
            webView.translatesAutoresizingMaskIntoConstraints = true
            webView.frame = NSRect(origin: NSPoint(x: Self.playerInset, y: Self.playerControlsHeight), size: Self.playerSize)
            panel.contentView?.addSubview(webView)
        }
        Self.keepOnScreen(panel)
        panel.orderFrontRegardless()
        onPlayerWindowShown?()
    }

    /// Brings the player forward, starting it again if it was closed. False when the song doesn't play on the web.
    func revealPlayerWindow() -> Bool {
        guard let source = currentTrack?.source, source != .local, !isSpotifyDesktopActive, !isMirroring else { return false }
        if let webView { attachWebViewToHostPanelIfNeeded(webView) } else { togglePlayPause() }
        return true
    }

    func closePlayerWindow() {
        pause()
        webHostPanel?.orderOut(nil)
    }

    private func makePlayerPanel() -> NSPanel {
        let size = NSSize(
            width: Self.playerSize.width + Self.playerInset * 2,
            height: Self.playerSize.height + Self.playerInset + Self.playerControlsHeight
        )
        let panel = NotchPanel(
            contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.title = "Player"
        let content = NSView(frame: NSRect(origin: .zero, size: size))
        content.wantsLayer = true
        content.layer?.backgroundColor = NSColor(red: 0.086, green: 0.09, blue: 0.082, alpha: 1).cgColor
        content.layer?.cornerRadius = 18
        content.layer?.cornerCurve = .continuous
        content.layer?.masksToBounds = true
        let controls = NSHostingView(rootView: PlayerWindowControls(playback: self))
        controls.frame = NSRect(x: 0, y: 0, width: size.width, height: Self.playerControlsHeight)
        content.addSubview(controls)
        panel.contentView = content
        if let screen = NSScreen.main ?? NSScreen.screens.first {
            panel.setFrameOrigin(NSPoint(x: screen.visibleFrame.maxX - size.width - 16, y: screen.visibleFrame.minY + 16))
        }
        panel.setFrameAutosaveName("nt.playerWindow")
        return panel
    }

    private static func keepOnScreen(_ panel: NSPanel) {
        guard let area = (panel.screen ?? NSScreen.main ?? NSScreen.screens.first)?.visibleFrame else { return }
        var origin = panel.frame.origin
        origin.x = min(max(origin.x, area.minX + 8), area.maxX - panel.frame.width - 8)
        origin.y = min(max(origin.y, area.minY + 8), area.maxY - panel.frame.height - 8)
        if origin != panel.frame.origin { panel.setFrameOrigin(origin) }
    }

    /// The player has buttons of its own. Whatever is pressed there shows in the notch too.
    func playerReported(playing: Bool, token: Int) {
        guard token == playbackGeneration else { return }
        // Nothing may play once its window is closed.
        if playing, webHostPanel?.isVisible == false { pauseWeb(); return }
        if playing, status == .paused { resume() } else if !playing, status == .playing { pause() }
    }
}

extension WebPlaybackDelegate: WKUIDelegate, WKScriptMessageHandler {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let playing = body["playing"] as? Bool, let token = body["token"] as? Int else { return }
        engine?.playerReported(playing: playing, token: token)
    }

    /// Links in a player, such as “Watch on YouTube”, open in the browser.
    func webView(
        _ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
        for action: WKNavigationAction, windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        open(action.request.url)
        return nil
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard action.navigationType == .linkActivated, action.targetFrame?.isMainFrame != false else { return .allow }
        open(action.request.url)
        return .cancel
    }

    private func open(_ url: URL?) {
        guard let url, url.scheme == "https" else { return }
        engine?.pause()
        NSWorkspace.shared.open(url)
    }
}

/// The strip under the player. It never covers the video.
struct PlayerWindowControls: View {
    let playback: PlaybackEngine

    private var isError: Bool { playback.errorMessage != nil }

    var body: some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                Text(playback.currentTrack?.title ?? "")
                    .font(MagnetiteFont.rowTitle)
                    .foregroundStyle(MagnetiteColor.textPrimary)
                Text(playback.errorMessage ?? "\(playback.currentTrack?.artist ?? "") · \(playback.currentTrack?.source.rawValue ?? "")")
                    .font(MagnetiteFont.timestamp)
                    .foregroundStyle(MagnetiteColor.textSecondary)
            }
            .lineLimit(1)
            Spacer(minLength: 8)
            if isError, let link = playback.currentTrack.flatMap({ URL(string: $0.urlString) }) {
                SoftPillButton(title: "Open in browser") {
                    playback.cancelErrorAdvance()
                    NSWorkspace.shared.open(link)
                }
            } else {
                IconHaloButton(systemName: playback.showsPause ? "pause.fill" : "play.fill", label: "Play or Pause", size: 13) {
                    playback.togglePlayPause()
                }
            }
            IconHaloButton(systemName: "forward.fill", label: "Next", size: 12) { playback.onRemoteSkip?(true) }
            IconHaloButton(systemName: "xmark", label: "Close and pause", size: 11, tint: MagnetiteColor.textSecondary) {
                playback.closePlayerWindow()
            }
        }
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
#endif
