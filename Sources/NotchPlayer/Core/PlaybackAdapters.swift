import Foundation
import MediaPlayer
import WebKit

extension PlaybackEngine {
    func playYouTubeEmbed(_ track: TrackRecord) {
        guard let url = URL(string: track.urlString),
              let videoID = DropParser.youtubeVideoID(from: url),
              let embedURL = URL(string: "https://www.youtube.com/embed/\(videoID)?autoplay=1&playsinline=1&enablejsapi=1") else {
            markError("Invalid YouTube ID")
            return
        }
        let embedView = ensureWebView()
        var request = URLRequest(url: embedURL)
        request.setValue("https://www.youtube.com/", forHTTPHeaderField: "Referer")
        embedView.load(request)
        markPlaying()
    }

    func playSoundCloudEmbed(_ track: TrackRecord) {
        guard let encoded = track.urlString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            markError("Invalid SoundCloud URL")
            return
        }
        let embedView = ensureWebView()
        let html = """
        <!doctype html><html><body style="margin:0;background:#000;">
        <iframe width="100%" height="166" scrolling="no" frameborder="no" allow="autoplay"
          src="https://w.soundcloud.com/player/?url=\(encoded)&auto_play=true"></iframe>
        </body></html>
        """
        embedView.loadHTMLString(html, baseURL: URL(string: "https://soundcloud.com"))
        markPlaying()
    }

    func playSpotifyBridge(_ track: TrackRecord) {
        let script = "tell application \"Spotify\" to play track \"\(track.urlString)\""
        if let appleScript = NSAppleScript(source: script) {
            var errorInfo: NSDictionary?
            appleScript.executeAndReturnError(&errorInfo)
            if errorInfo == nil {
                markPlaying()
                return
            }
        }
        let embedView = ensureWebView()
        let embedURLString = track.urlString.replacingOccurrences(of: "open.spotify.com/", with: "open.spotify.com/embed/")
        if let url = URL(string: embedURLString) {
            embedView.load(URLRequest(url: url))
            markPlaying()
        } else {
            markError("30s Preview · Open in Spotify")
        }
    }

    func setupRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            MainActor.assumeIsolated { self?.togglePlayPause() }
            return .success
        }
        center.playCommand.addTarget { [weak self] _ in
            MainActor.assumeIsolated { self?.resume() }
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            MainActor.assumeIsolated { self?.pause() }
            return .success
        }
    }

    func attachWebViewToHostPanelIfNeeded(_ wv: WKWebView) {
        guard activeSubView != .video else { return }
        if webHostPanel == nil {
            let host = NSPanel(
                contentRect: NSRect(x: 0, y: 0, width: 320, height: 220),
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            host.isOpaque = false
            host.alphaValue = 0.01
            host.ignoresMouseEvents = true
            host.hasShadow = false
            host.level = .normal
            host.collectionBehavior = [.canJoinAllSpaces, .ignoresCycle]
            host.orderBack(nil)
            webHostPanel = host
        }
        if wv.superview !== webHostPanel?.contentView {
            wv.removeFromSuperview()
            wv.frame = NSRect(x: 0, y: 0, width: 320, height: 220)
            webHostPanel?.contentView?.addSubview(wv)
        }
        webHostPanel?.orderBack(nil)
    }

    func updateNowPlayingInfo() {
        guard enableSystemAdapters, let track = currentTrack else { return }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artist,
            MPMediaItemPropertyPlaybackDuration: durationSeconds,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: elapsedSeconds,
            MPNowPlayingInfoPropertyPlaybackRate: status == .playing ? playbackSpeed : 0.0
        ]
    }
}
