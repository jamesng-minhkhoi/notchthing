import Foundation

/// SoundCloud plays inside a frame on another site, so page scripts cannot reach its audio.
/// The page drives it through SoundCloud's own widget API and exposes it as `window.ntMedia`,
/// which behaves like the `<video>` element the other web sources have.
nonisolated enum SoundCloudPage {
    /// Tells the app when someone presses play or pause in the player itself. What the app asked for (`wants`), the end
    /// of a song (`over`), and a pause that lasts a moment are not news: echoing those would undo a quick pause and play.
    static func reportJS(token: Int) -> String {
        """
        var wants=true, over=false;
        function saw(playing){ setTimeout(function(){
          if(over||wants===playing||window.ntMedia.paused===playing) return;
          wants=playing;
          try{ webkit.messageHandlers.ntPlayer.postMessage({token:\(token), playing:playing}); }catch(e){}
        },400); }
        """
    }

    static func html(trackURL: String, startAt: Double = 0, token: Int = 0) -> String? {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&+#\"'<>")
        guard let encoded = trackURL.addingPercentEncoding(withAllowedCharacters: allowed) else { return nil }
        return """
        <!doctype html><html><body style="margin:0;background:#000;">
        <iframe id="sc" width="100%" height="166" scrolling="no" frameborder="no" allow="autoplay"
          src="https://w.soundcloud.com/player/?url=\(encoded)&auto_play=true"></iframe>
        <script src="https://w.soundcloud.com/player/api.js"></script>
        <script>
        (function(){
          var w=SC.Widget('sc'), E=SC.Widget.Events, start=\(startAt >= 2 ? startAt * 1000 : 0);
          var pos=0, dur=0, paused=true, last=true;
          \(reportJS(token: token))
          window.ntMedia={
            get currentTime(){ return pos; },
            set currentTime(s){ pos=s; w.seekTo(s*1000); },
            // A set only counts as over after its last song.
            get duration(){ return last?dur:0; },
            get paused(){ return paused; },
            play:function(){ wants=true; w.play(); return Promise.resolve(); },
            pause:function(){ wants=false; w.pause(); },
            muted:false, volume:1, playbackRate:1, readyState:4, ntError:''
          };
          w.bind(E.READY,function(){ w.play(); });
          w.bind(E.PLAY,function(){
            paused=false; over=false; saw(true);
            w.getDuration(function(d){ dur=d/1000; });
            w.getSounds(function(all){ w.getCurrentSoundIndex(function(i){ last=i>=all.length-1; }); });
            if(start>0){ var s=start; start=0; w.seekTo(s); }
          });
          w.bind(E.PAUSE,function(){ paused=true; saw(false); });
          w.bind(E.PLAY_PROGRESS,function(e){ if(start===0) pos=e.currentPosition/1000; });
          w.bind(E.FINISH,function(){ over=true; if(last&&dur>0) pos=dur; });
          w.bind(E.ERROR,function(){ window.ntMedia.ntError='SoundCloud can\\'t play this'; });
        })();
        </script>
        </body></html>
        """
    }
}

extension PlaybackEngine {
    /// The page's media element, whichever source is loaded.
    nonisolated static let mediaJS = "(window.ntMedia||document.querySelector('video,audio'))"

    func playSoundCloudEmbed(_ track: TrackRecord, startAt: Double = 0) {
        guard let html = SoundCloudPage.html(trackURL: track.urlString, startAt: startAt, token: playbackGeneration) else {
            markError("Invalid SoundCloud URL")
            return
        }
        TraceLog.write("SoundCloud", "loading url=\(track.urlString)")
        ensureWebView().loadHTMLString(html, baseURL: URL(string: "https://soundcloud.com"))
        markPlaying()
    }

    /// Reloads the page freed during a long pause and carries on from where it was.
    func recreateReclaimedAdapter(for track: TrackRecord, resumeAt: Double) {
        switch track.source {
        case .youtube: playYouTubeEmbed(track, startAt: resumeAt)
        case .soundcloud: playSoundCloudEmbed(track, startAt: resumeAt)
        case .spotify: playSpotifyBridge(track)
        case .local: break
        }
    }
}
