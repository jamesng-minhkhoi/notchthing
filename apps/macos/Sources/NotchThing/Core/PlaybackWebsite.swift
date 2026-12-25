#if !APPSTORE
import AppKit
import WebKit

/// How the website edition plays YouTube: the watch page, with the player shown in the notch when asked for.
extension WebPlaybackDelegate {
    func probe(_ webView: WKWebView) {
        let expectedGen = engine?.playbackGeneration
        let isVideoVisible = engine?.activeSubView == .video
        let targetQuality = isVideoVisible ? "medium" : "small"
        let targetRate = (engine?.supportsSpeedControl == true ? engine?.playbackSpeed : nil) ?? 1.0
        let probeJS = Self.probeScript(targetQuality: targetQuality, targetRate: targetRate)
        webView.evaluateJavaScript(probeJS) { [weak self] res, error in
            TraceLog.write("WKWebView", "didFinish probe=\(String(describing: res)) jsErr=\(String(describing: error))")
            if let jsonStr = res as? String,
               let data = jsonStr.data(using: .utf8),
               let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let errText = obj["err"] as? String, !errText.isEmpty {
                MainActor.assumeIsolated {
                    guard let engine = self?.engine,
                          let expectedGen,
                          engine.playbackGeneration == expectedGen else { return }
                    engine.markError(errText)
                }
            }
        }
    }

    private static func probeScript(targetQuality: String, targetRate: Double) -> String {
        """
        (function(){
          if(location.hostname.includes('youtube.com') && location.pathname === '/watch'){
            var st=document.getElementById('np-yt-style')||document.createElement('style');
            st.id='np-yt-style';
            st.textContent='#masthead-container,#secondary,#below,#comments,ytd-miniplayer,ytd-live-chat-frame{display:none!important;}'
              +'#movie_player{position:fixed!important;inset:0!important;'
              +'width:100vw!important;height:100vh!important;z-index:9999!important;}';
            document.head&&document.head.appendChild(st);
            var sels=['#secondary','#below','#comments','#masthead-container','ytd-miniplayer',
              'ytd-live-chat-frame','ytd-merch-shelf-renderer'];
            sels.forEach(function(sel){
              var el=document.querySelector(sel); if(el&&el.parentNode) el.parentNode.removeChild(el);
            });
            var mp=document.getElementById('movie_player');
            if(mp && typeof mp.setPlaybackQualityRange==='function'){
              try{ mp.setPlaybackQualityRange('\(targetQuality)','\(targetQuality)'); }catch(e){}
            }
          }
          var v=\(PlaybackEngine.mediaJS);
          var errEl=document.querySelector('.ytp-error-content-wrap-reason,.ytp-error-content-wrap');
          var err=errEl?errEl.innerText.trim():'';
          if(v){
            v.muted=false;
            v.volume=1.0;
            v.playbackRate=\(targetRate);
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
    }
}

extension PlaybackEngine {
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

    func attachWebViewToHostPanelIfNeeded(_ wv: WKWebView) {
        guard activeSubView != .video else { return }
        if webHostPanel == nil {
            let host = NSPanel(
                contentRect: NSRect(x: 0, y: 0, width: 320, height: 220),
                styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false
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

    static let pollScript = """
    (function(){
      var v=\(PlaybackEngine.mediaJS);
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
      return {t:v.currentTime||0, d:v.duration||0, p:v.paused, m:v.muted, vol:v.volume, rs:v.readyState, e:v.ntError||'', ad:isAd, skip:canSkip};
    })();
    """

    func prepareWeb(_ config: WKWebViewConfiguration) {
        config.suppressesIncrementalRendering = true
        installMemorySavingContentRules(on: config.userContentController)
    }

    func finishWeb(_ webView: WKWebView, delegate: WebPlaybackDelegate) {
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
            + "AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"
    }

    /// Only the App Store edition has a player window.
    func revealPlayerWindow() -> Bool { false }
}
#endif
