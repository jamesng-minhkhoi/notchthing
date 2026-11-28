import AVFoundation
import Foundation
import MediaPlayer
import WebKit

final class WebPlaybackDelegate: NSObject, WKNavigationDelegate {
    private weak var engine: PlaybackEngine?
    init(engine: PlaybackEngine) { self.engine = engine }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation?) {
        TraceLog.write("WKWebView", "didFinish url=\(webView.url?.absoluteString ?? "nil")")
        let probeJS = """
        (function(){
          var v=document.querySelector('video');
          var err=document.querySelector('.ytp-error-content-wrap-reason')?.innerText || '';
          if(v){
            v.muted=false;
            v.volume=1.0;
            if(v.paused){ v.play().catch(function(e){}); }
          }
          return JSON.stringify({
            hasVideo:!!v, paused:v?v.paused:null, muted:v?v.muted:null,
            vol:v?v.volume:null, t:v?v.currentTime:0, d:v?v.duration:0, err:err
          });
        })();
        """
        webView.evaluateJavaScript(probeJS) { res, error in
            TraceLog.write("WKWebView", "didFinish probe=\(String(describing: res)) jsErr=\(String(describing: error))")
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation?, withError error: Error) {
        TraceLog.write("WKWebView", "didFail error=\(error.localizedDescription)")
        engine?.markError(error.localizedDescription)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation?, withError error: Error) {
        TraceLog.write("WKWebView", "didFailProvisional error=\(error.localizedDescription)")
        engine?.markError(error.localizedDescription)
    }
}

extension PlaybackEngine {
    func playLocal(_ track: TrackRecord) {
        let fallback = URL(string: track.urlString)?.path ?? track.urlString
        let resolved = BookmarkStore.resolve(bookmarkData: track.bookmarkData, fallbackPath: fallback)
        guard let fileURL = resolved.url else {
            markError(resolved.health == .tccDenied ? "Folder access needed" : "File moved")
            return
        }
        _ = fileURL.startAccessingSecurityScopedResource()
        let item = AVPlayerItem(url: fileURL)
        let player = AVPlayer(playerItem: item)
        self.avPlayer = player
        let interval = CMTime(seconds: 0.2, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            MainActor.assumeIsolated {
                guard let self else { return }
                let el = time.seconds.isFinite ? time.seconds : 0
                let dur = player.currentItem?.duration.seconds ?? 0
                self.updateWebProgress(elapsed: el, duration: dur.isFinite ? dur : 0)
            }
        }
        player.play()
        player.rate = Float(playbackSpeed)
        markPlaying()
    }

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
        TraceLog.write("YouTube", "loading embedURL=\(embedURL.absoluteString)")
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
        TraceLog.write("SoundCloud", "loading url=\(track.urlString)")
        embedView.loadHTMLString(html, baseURL: URL(string: "https://soundcloud.com"))
        markPlaying()
    }

    func playSpotifyBridge(_ track: TrackRecord) {
        let script = "tell application \"Spotify\" to play track \"\(track.urlString)\""
        if let appleScript = NSAppleScript(source: script) {
            var errorInfo: NSDictionary?
            appleScript.executeAndReturnError(&errorInfo)
            if errorInfo == nil {
                TraceLog.write("Spotify", "AppleScript played url=\(track.urlString)")
                markPlaying()
                return
            }
            TraceLog.write("Spotify", "AppleScript failed err=\(String(describing: errorInfo))")
        }
        let embedView = ensureWebView()
        let embedURLString = track.urlString.replacingOccurrences(of: "open.spotify.com/", with: "open.spotify.com/embed/")
        if let url = URL(string: embedURLString) {
            TraceLog.write("Spotify", "loading embed fallback=\(url.absoluteString)")
            embedView.load(URLRequest(url: url))
            markPlaying()
        } else {
            markError("30s Preview · Open in Spotify")
        }
    }

    func pollWebMediaState() {
        guard let webView else { return }
        let js = """
        (function(){
          var v=document.querySelector('video,audio');
          if(!v) return null;
          if(v.muted){ v.muted=false; v.volume=1.0; }
          var muteBtn=document.querySelector('.ytp-mute-button');
          if(muteBtn && muteBtn.getAttribute('data-title-no-tooltip')==='Unmute'){ muteBtn.click(); }
          return {t:v.currentTime||0, d:v.duration||0, p:v.paused, m:v.muted, vol:v.volume, rs:v.readyState};
        })();
        """
        webView.evaluateJavaScript(js) { [weak self] res, _ in
            guard let dict = res as? [String: Any] else { return }
            let elapsed = dict["t"] as? Double ?? 0
            let dur = dict["d"] as? Double ?? 0
            let muted = dict["m"] as? Bool ?? false
            let paused = dict["p"] as? Bool ?? false
            if Int(elapsed) % 3 == 0 {
                let elStr = String(format: "%.1f", elapsed)
                let durStr = String(format: "%.1f", dur)
                TraceLog.write("WebPoll", "t=\(elStr) d=\(durStr) paused=\(paused) muted=\(muted)")
            }
            MainActor.assumeIsolated {
                self?.updateWebProgress(elapsed: elapsed, duration: dur)
            }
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
            host.alphaValue = 0.005
            host.ignoresMouseEvents = true
            host.hasShadow = false
            host.level = .floating
            host.collectionBehavior = [.canJoinAllSpaces, .ignoresCycle]
            webHostPanel = host
        }
        if wv.superview !== webHostPanel?.contentView {
            wv.removeFromSuperview()
            wv.frame = NSRect(x: 0, y: 0, width: 320, height: 220)
            webHostPanel?.contentView?.addSubview(wv)
        }
        // Keep non-occluded in WindowServer so WebKit does not suspend media playback
        webHostPanel?.orderFrontRegardless()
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
