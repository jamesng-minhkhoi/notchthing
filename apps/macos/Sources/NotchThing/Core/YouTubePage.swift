#if APPSTORE
import Foundation

/// YouTube's own player, driven through the interface YouTube documents for apps. Nothing in it is hidden, covered or
/// changed, and ads play as YouTube serves them. The page exposes it as `window.ntMedia`, like the SoundCloud page.
nonisolated enum YouTubePage {
    /// YouTube asks apps to name themselves with an https address built from their bundle ID.
    static func origin(bundleID: String? = Bundle.main.bundleIdentifier) -> String {
        "https://" + (bundleID ?? "com.notchthing.app").lowercased()
    }

    static func watchURL(videoID: String) -> URL? { URL(string: "https://www.youtube.com/watch?v=\(videoID)") }

    static func html(videoID: String, origin: String, startAt: Double = 0, rate: Double = 1, token: Int = 0) -> String? {
        guard videoID.range(of: "^[A-Za-z0-9_-]{11}$", options: .regularExpression) != nil else { return nil }
        return """
        <!doctype html><html><head><meta name="referrer" content="strict-origin-when-cross-origin"></head>
        <body style="margin:0;background:#000;overflow:hidden;">
        <div id="player"></div>
        <script>
        (function(){
          var p=null, ready=false, state=-1, wantedRate=\(rate), mute=false;
          \(SoundCloudPage.reportJS(token: token))
          window.ntMedia={
            get currentTime(){ return ready?(p.getCurrentTime()||0):0; },
            set currentTime(s){ if(ready) p.seekTo(s,true); },
            get duration(){ return ready?(p.getDuration()||0):0; },
            get paused(){ return state!==1&&state!==3; },
            play:function(){ wants=true; if(ready) p.playVideo(); return Promise.resolve(); },
            pause:function(){ wants=false; if(ready) p.pauseVideo(); },
            get playbackRate(){ return wantedRate; },
            set playbackRate(r){ wantedRate=r; if(ready) p.setPlaybackRate(r); },
            get muted(){ return mute; },
            set muted(m){ mute=m; if(ready){ if(m) p.mute(); else p.unMute(); } },
            volume:1, readyState:4, ntError:''
          };
          window.onYouTubeIframeAPIReady=function(){
            p=new YT.Player('player',{
              width:'100%', height:'100%', videoId:'\(videoID)',
              playerVars:{autoplay:1, playsinline:1, rel:0, start:\(Int(startAt)), origin:'\(origin)'},
              events:{
                onReady:function(){ ready=true; if(mute) p.mute(); if(wantedRate!==1) p.setPlaybackRate(wantedRate); if(wants) p.playVideo(); else p.pauseVideo(); },
                onStateChange:function(e){ state=e.data; over=state===0; if(state===1||state===2) saw(state===1); },
                onError:function(e){
                  window.ntMedia.ntError=(e.data===101||e.data===150)?'Only plays on YouTube':(e.data===100?'Video not found':'YouTube can\\'t play this');
                }
              }
            });
          };
        })();
        </script>
        <style>html,body,#player{width:100%;height:100%;border:0}</style>
        <script src="https://www.youtube.com/iframe_api"></script>
        </body></html>
        """
    }
}
#endif
