import AVFoundation
import Foundation
import MediaPlayer
import WebKit

final class WebPlaybackDelegate: NSObject, WKNavigationDelegate {
    private weak var engine: PlaybackEngine?
    init(engine: PlaybackEngine) { self.engine = engine }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation?) {
        let currentURL = webView.url?.absoluteString ?? "nil"
        TraceLog.write("WKWebView", "didFinish url=\(currentURL)")
        let isVideoVisible = engine?.activeSubView == .video
        let targetQuality = isVideoVisible ? "medium" : "small"
        let probeJS = """
        (function(){
          if(location.hostname.includes('youtube.com') && location.pathname === '/watch'){
            var st=document.getElementById('np-yt-style')||document.createElement('style');
            st.id='np-yt-style';
            st.textContent='#masthead-container,#secondary,#below,#comments,ytd-miniplayer,ytd-live-chat-frame{display:none!important;}'
              +'#movie_player{position:fixed!important;inset:0!important;'
              +'width:100vw!important;height:100vh!important;z-index:9999!important;}';
            document.head&&document.head.appendChild(st);
            ['#secondary','#below','#comments','#masthead-container','ytd-miniplayer','ytd-live-chat-frame','ytd-merch-shelf-renderer'].forEach(function(sel){
              var el=document.querySelector(sel); if(el&&el.parentNode) el.parentNode.removeChild(el);
            });
            var mp=document.getElementById('movie_player');
            if(mp && typeof mp.setPlaybackQualityRange==='function'){
              try{ mp.setPlaybackQualityRange('\(targetQuality)','\(targetQuality)'); }catch(e){}
            }
          }
          var v=document.querySelector('video');
          var errEl=document.querySelector('.ytp-error-content-wrap-reason,.ytp-error-content-wrap');
          var err=errEl?errEl.innerText.trim():'';
          if(v){
            v.muted=false;
            v.volume=1.0;
            if(v.paused){ v.play().catch(function(e){}); }
          }
          var auto=document.querySelector('.ytp-autonav-toggle-button');
          if(auto && auto.getAttribute('aria-checked')==='true'){ auto.click(); }
          return JSON.stringify({
            hasVideo:!!v, paused:v?v.paused:null, muted:v?v.muted:null,
            vol:v?v.volume:null, rs:v?v.readyState:null, t:v?v.currentTime:0, d:v?v.duration:0, err:err
          });
        })();
        """
        webView.evaluateJavaScript(probeJS) { [weak self] res, error in
            TraceLog.write("WKWebView", "didFinish probe=\(String(describing: res)) jsErr=\(String(describing: error))")
            if let jsonStr = res as? String,
               let data = jsonStr.data(using: .utf8),
               let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let errText = obj["err"] as? String, !errText.isEmpty {
                MainActor.assumeIsolated { self?.engine?.markError(errText) }
            }
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation?, withError error: Error) {
        if (error as NSError).code == NSURLErrorCancelled { return }
        TraceLog.write("WKWebView", "didFail error=\(error.localizedDescription)")
        engine?.markError(error.localizedDescription)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation?, withError error: Error) {
        if (error as NSError).code == NSURLErrorCancelled { return }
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
        if fileURL.startAccessingSecurityScopedResource() {
            activeSecurityScopedURL = fileURL
        }
        let item = AVPlayerItem(url: fileURL)
        let player = AVPlayer(playerItem: item)
        self.avPlayer = player
        let interval = CMTime(seconds: 0.2, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self, weak player] time in
            MainActor.assumeIsolated {
                guard let self else { return }
                let el = time.seconds.isFinite ? time.seconds : 0
                let dur = player?.currentItem?.duration.seconds ?? 0
                self.updateWebProgress(elapsed: el, duration: dur.isFinite ? dur : 0)
            }
        }
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.didNotifyTrackEnd else { return }
                self.didNotifyTrackEnd = true
                self.onTrackEnded?()
            }
        }
        player.play()
        player.rate = Float(playbackSpeed)
        markPlaying()
    }

    func playYouTubeEmbed(_ track: TrackRecord, startAt: Double = 0) {
        let startSuffix = startAt >= 2 ? "&t=\(Int(startAt))s" : ""
        guard let url = URL(string: track.urlString),
              let videoID = DropParser.youtubeVideoID(from: url),
              let watchURL = URL(string: "https://www.youtube.com/watch?v=\(videoID)\(startSuffix)") else {
            markError("Invalid YouTube ID")
            return
        }
        let embedView = ensureWebView()
        TraceLog.write("YouTube", "loading watchURL=\(watchURL.absoluteString)")
        embedView.load(URLRequest(url: watchURL))
        markPlaying()
    }

    func applyYouTubeQualityCap(forVideoVisible: Bool) {
        guard currentTrack?.source == .youtube, let webView else { return }
        let q = forVideoVisible ? "medium" : "small"
        let js = """
        (function(){
          var mp=document.getElementById('movie_player');
          if(mp && typeof mp.setPlaybackQualityRange==='function'){
            try{ mp.setPlaybackQualityRange('\(q)','\(q)'); }catch(e){}
          }
        })();
        """
        webView.evaluateJavaScript(js)
    }

    func installMemorySavingContentRules(on controller: WKUserContentController) {
        // WebKit WKContentRuleList does not support regex disjunctions (`|`); use separate rules.
        let rulesJSON = """
        [
          {"trigger":{"url-filter":"^https?://i\\\\.ytimg\\\\.com/"},"action":{"type":"block"}},
          {"trigger":{"url-filter":"^https?://yt3\\\\.ggpht\\\\.com/"},"action":{"type":"block"}},
          {"trigger":{"url-filter":"^https?://fonts\\\\.gstatic\\\\.com/"},"action":{"type":"block"}},
          {"trigger":{"url-filter":"^https?://[^/]*doubleclick\\\\.net/"},"action":{"type":"block"}},
          {"trigger":{"url-filter":"^https?://[^/]*googlesyndication\\\\.com/"},"action":{"type":"block"}},
          {"trigger":{"url-filter":"^https?://[^/]*google-analytics\\\\.com/"},"action":{"type":"block"}}
        ]
        """
        WKContentRuleListStore.default()?.compileContentRuleList(
            forIdentifier: "nt-yt-memory-saver-v2",
            encodedContentRuleList: rulesJSON
        ) { list, error in
            if let error {
                TraceLog.write("WKWebView", "contentRuleList error=\(error.localizedDescription)")
                return
            }
            guard let list else { return }
            MainActor.assumeIsolated {
                controller.add(list)
            }
        }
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
        let spotifyURI = Self.spotifyURI(from: track.urlString) ?? track.urlString
        let script = "tell application \"Spotify\" to play track \"\(spotifyURI)\""
        if let appleScript = NSAppleScript(source: script) {
            var errorInfo: NSDictionary?
            appleScript.executeAndReturnError(&errorInfo)
            if errorInfo == nil {
                TraceLog.write("Spotify", "AppleScript played uri=\(spotifyURI)")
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

    private static func spotifyURI(from urlString: String) -> String? {
        guard let url = URL(string: urlString),
              let host = url.host?.lowercased(), host.contains("spotify.com") else { return nil }
        let parts = url.pathComponents.filter { $0 != "/" }
        guard parts.count >= 2 else { return nil }
        return "spotify:\(parts[0]):\(parts[1])"
    }

    func skipYouTubeAd() {
        guard let webView else { return }
        let js = """
        (function(){
          var sels='.ytp-skip-ad-button,.ytp-ad-skip-button,.ytp-ad-skip-button-modern,button[id^="skip-button"]';
          var b=document.querySelector(sels);
          if(!b) return null;
          var r=b.getBoundingClientRect();
          b.click();
          return {x:r.left+r.width/2, y:r.top+r.height/2, w:r.width, h:r.height};
        })();
        """
        webView.evaluateJavaScript(js) { res, _ in
            guard let dict = res as? [String: Any],
                  let x = dict["x"] as? Double, let y = dict["y"] as? Double,
                  let win = webView.window else { return }
            let ptInWeb = NSPoint(x: x, y: webView.isFlipped ? y : webView.bounds.height - y)
            let ptInWin = webView.convert(ptInWeb, to: nil)
            if let down = NSEvent.mouseEvent(
                with: .leftMouseDown, location: ptInWin, modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: win.windowNumber,
                context: nil, eventNumber: 0, clickCount: 1, pressure: 1
            ), let up = NSEvent.mouseEvent(
                with: .leftMouseUp, location: ptInWin, modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: win.windowNumber,
                context: nil, eventNumber: 0, clickCount: 1, pressure: 0
            ) {
                webView.mouseDown(with: down)
                webView.mouseUp(with: up)
            }
            TraceLog.write("YouTube", "skipAd nativeClick x=\(Int(x)) y=\(Int(y))")
        }
    }

    func pollWebMediaState() {
        guard let webView else { return }
        let expectedGen = playbackGeneration
        let js = """
        (function(){
          var v=document.querySelector('video,audio');
          if(!v) return null;
          if(v.muted){ v.muted=false; v.volume=1.0; }
          var muteBtn=document.querySelector('.ytp-mute-button');
          if(muteBtn && muteBtn.getAttribute('data-title-no-tooltip')==='Unmute'){ muteBtn.click(); }
          var autoBtn=document.querySelector('.ytp-autonav-toggle-button');
          if(autoBtn && autoBtn.getAttribute('aria-checked')==='true'){ autoBtn.click(); }
          var isAd=!!document.querySelector('#movie_player.ad-showing,.ad-interrupting');
          var skipSel='.ytp-skip-ad-button,.ytp-ad-skip-button,.ytp-ad-skip-button-modern,button[id^="skip-button"]';
          var skipBtn=document.querySelector(skipSel);
          var skipTxt=skipBtn?(skipBtn.innerText||'').trim():'';
          var canSkip=!!(isAd && skipBtn && skipBtn.offsetParent!==null && !skipBtn.disabled && !/^\\d+$/.test(skipTxt));
          return {t:v.currentTime||0, d:v.duration||0, p:v.paused, m:v.muted, vol:v.volume, rs:v.readyState, ad:isAd, skip:canSkip};
        })();
        """
        webView.evaluateJavaScript(js) { [weak self] res, _ in
            guard let dict = res as? [String: Any] else { return }
            let elapsed = dict["t"] as? Double ?? 0
            let dur = dict["d"] as? Double ?? 0
            let muted = dict["m"] as? Bool ?? false
            let paused = dict["p"] as? Bool ?? false
            let rs = dict["rs"] as? Int ?? -1
            let isAd = dict["ad"] as? Bool ?? false
            let canSkip = dict["skip"] as? Bool ?? false
            if Int(elapsed) % 3 == 0 {
                let elStr = String(format: "%.1f", elapsed)
                let durStr = String(format: "%.1f", dur)
                TraceLog.write("WebPoll", "t=\(elStr) d=\(durStr) paused=\(paused) muted=\(muted) rs=\(rs) ad=\(isAd)")
            }
            MainActor.assumeIsolated {
                guard let self, self.playbackGeneration == expectedGen, self.status == .playing else { return }
                self.updateAdState(isAd: isAd, canSkip: canSkip)
                self.updateWebProgress(elapsed: elapsed, duration: dur)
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
            wv.translatesAutoresizingMaskIntoConstraints = true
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
