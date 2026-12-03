import AVFoundation
import Foundation
import MediaPlayer
import Observation
import WebKit

@Observable
final class PlaybackEngine: NSObject {
    private(set) var currentTrack: TrackRecord?
    private(set) var status: PlaybackStatus = .stopped
    private(set) var elapsedSeconds: Double = 0
    private(set) var durationSeconds: Double = 0
    private(set) var isAdPlaying: Bool = false
    private(set) var canSkipAd: Bool = false
    private(set) var playbackSpeed: Double = 1.0
    private(set) var sleepTimerRemaining: TimeInterval?
    private(set) var stopAfterCurrentTrack: Bool = false
    private(set) var loopEnabled: Bool = false
    private(set) var shuffleEnabled: Bool = false
    private(set) var activeSubView: HUDSubView = .player
    private(set) var externalMirrorTitle: String?
    private(set) var externalMirrorArtist: String?

    var avPlayer: AVPlayer?
    var activeSecurityScopedURL: URL?
    var timeObserver: Any?
    var endObserver: Any?
    var didNotifyTrackEnd = false
    private(set) var playbackGeneration: Int = 0
    var onTrackEnded: (() -> Void)?
    var onDurationLearned: ((UUID, Double) -> Void)?
    private var webTimerTask: Task<Void, Never>?
    private var idleTeardownTask: Task<Void, Never>?
    private var sleepTimerTask: Task<Void, Never>?
    var webHostPanel: NSPanel?
    var webDelegate: WebPlaybackDelegate?
    private(set) var webView: WKWebView?
    private var webViewWasReclaimedWhilePaused = false
    let enableSystemAdapters: Bool

    var supportsSpeedControl: Bool {
        guard let source = currentTrack?.source else { return false }
        return source == .local || source == .youtube
    }

    var isPlaying: Bool { status == .playing }

    init(enableSystemAdapters: Bool = true) {
        self.enableSystemAdapters = enableSystemAdapters
        super.init()
        if enableSystemAdapters {
            setupRemoteCommands()
        }
    }

    func prime(_ track: TrackRecord) {
        guard currentTrack == nil else { return }
        currentTrack = track
        durationSeconds = track.durationSeconds ?? 0
        elapsedSeconds = 0
        status = .stopped
    }

    func play(_ track: TrackRecord) {
        idleTeardownTask?.cancel()
        idleTeardownTask = nil
        webViewWasReclaimedWhilePaused = false
        stopCurrentAdapters()
        if track.source == .local {
            teardownWebView()
        }
        playbackGeneration += 1
        didNotifyTrackEnd = false
        currentTrack = track
        externalMirrorTitle = nil
        externalMirrorArtist = nil
        elapsedSeconds = 0
        durationSeconds = track.durationSeconds ?? 0
        isAdPlaying = false
        canSkipAd = false
        status = .loading

        if track.source != .youtube && activeSubView == .video {
            activeSubView = .player
        }

        if !enableSystemAdapters {
            status = .playing
            return
        }

        TraceLog.write("Playback", "play source=\(track.source.rawValue) title='\(track.title)' url=\(track.urlString)")
        switch track.source {
        case .local:
            playLocal(track)
        case .youtube:
            playYouTubeEmbed(track)
        case .soundcloud:
            playSoundCloudEmbed(track)
        case .spotify:
            playSpotifyBridge(track)
        }
        updateNowPlayingInfo()
    }

    func togglePlayPause() {
        switch status {
        case .playing:
            pause()
        case .paused:
            resume()
        case .stopped:
            if let track = currentTrack { play(track) }
        default:
            break
        }
    }

    func pause() {
        avPlayer?.pause()
        webTimerTask?.cancel()
        webTimerTask = nil
        webView?.evaluateJavaScript("document.querySelector('video')?.pause();")
        status = .paused
        updateNowPlayingInfo()
        scheduleIdleWebViewTeardown()
    }

    func resume() {
        idleTeardownTask?.cancel()
        idleTeardownTask = nil
        if webViewWasReclaimedWhilePaused, let track = currentTrack, track.source == .youtube {
            let resumeAt = elapsedSeconds
            webViewWasReclaimedWhilePaused = false
            playYouTubeEmbed(track, startAt: resumeAt)
            updateNowPlayingInfo()
            return
        }
        avPlayer?.play()
        avPlayer?.rate = Float(playbackSpeed)
        webView?.evaluateJavaScript("document.querySelector('video')?.play();")
        status = .playing
        if avPlayer == nil, webView != nil {
            startWebProgressPolling()
        }
        updateNowPlayingInfo()
    }

    func stop() {
        idleTeardownTask?.cancel()
        idleTeardownTask = nil
        webViewWasReclaimedWhilePaused = false
        stopCurrentAdapters()
        teardownWebView()
        playbackGeneration += 1
        status = .stopped
        elapsedSeconds = 0
        isAdPlaying = false
        canSkipAd = false
        if enableSystemAdapters {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        }
    }

    func seek(to seconds: Double) {
        let clamped = max(0, min(seconds, max(durationSeconds, 1)))
        elapsedSeconds = clamped
        if let avPlayer {
            avPlayer.seek(to: CMTime(seconds: clamped, preferredTimescale: 600))
        }
        webView?.evaluateJavaScript("var v=document.querySelector('video');if(v)v.currentTime=\(clamped);")
        updateNowPlayingInfo()
    }

    func setSpeed(_ speed: Double) {
        guard supportsSpeedControl else { return }
        playbackSpeed = speed
        if status == .playing {
            avPlayer?.rate = Float(speed)
        }
        webView?.evaluateJavaScript("var v=document.querySelector('video');if(v)v.playbackRate=\(speed);")
    }

    func setSubView(_ view: HUDSubView) {
        if view == .video && currentTrack?.source != .youtube { return }
        activeSubView = view
        if view != .video, let webView {
            attachWebViewToHostPanelIfNeeded(webView)
        }
        applyYouTubeQualityCap(forVideoVisible: view == .video)
    }

    func setSleepTimer(minutes: Int?) {
        sleepTimerTask?.cancel()
        guard let minutes else {
            sleepTimerRemaining = nil
            return
        }
        sleepTimerRemaining = TimeInterval(minutes * 60)
        sleepTimerTask = Task { [weak self] in
            while let self, let rem = self.sleepTimerRemaining, rem > 0, !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { break }
                self.sleepTimerRemaining = max(0, rem - 1)
                if self.sleepTimerRemaining == 0 {
                    self.pause()
                    self.sleepTimerRemaining = nil
                    break
                }
            }
        }
    }

    func updateExternalMirror(title: String?, artist: String?, isExternalPlaying: Bool) {
        // Preemption rule: never hijack if stash is playing or paused; only when stopped
        guard status == .stopped || status == .mirroringExternal else { return }
        if isExternalPlaying, let title, !title.isEmpty {
            externalMirrorTitle = title
            externalMirrorArtist = artist ?? "External App"
            status = .mirroringExternal
        } else if status == .mirroringExternal {
            externalMirrorTitle = nil
            externalMirrorArtist = nil
            status = .stopped
        }
    }

    func ensureWebView() -> WKWebView {
        if let webView {
            attachWebViewToHostPanelIfNeeded(webView)
            return webView
        }
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.mediaTypesRequiringUserActionForPlayback = []
        config.suppressesIncrementalRendering = true
        installMemorySavingContentRules(on: config.userContentController)
        let wv = WKWebView(frame: NSRect(x: 0, y: 0, width: 320, height: 220), configuration: config)
        let safariUA = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
            + "AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"
        wv.customUserAgent = safariUA
        let delegate = WebPlaybackDelegate(engine: self)
        wv.navigationDelegate = delegate
        self.webDelegate = delegate
        self.webView = wv
        attachWebViewToHostPanelIfNeeded(wv)
        return wv
    }

    func teardownWebView() {
        webTimerTask?.cancel()
        webTimerTask = nil
        guard let wv = webView else { return }
        wv.stopLoading()
        wv.navigationDelegate = nil
        wv.configuration.userContentController.removeAllContentRuleLists()
        wv.removeFromSuperview()
        webHostPanel?.orderOut(nil)
        webView = nil
        webDelegate = nil
        TraceLog.write("WKWebView", "teardownWebView reclaimed WebKit process")
    }

    private func scheduleIdleWebViewTeardown() {
        idleTeardownTask?.cancel()
        guard webView != nil else { return }
        idleTeardownTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(60))
            guard let self, !Task.isCancelled, self.status == .paused else { return }
            self.webViewWasReclaimedWhilePaused = true
            self.teardownWebView()
        }
    }

    func markPlaying() {
        status = .playing
        startWebProgressPolling()
    }

    func markError(_ message: String) {
        TraceLog.write("Playback", "error='\(message)'")
        status = .error(message)
    }
}

extension PlaybackEngine {
    func toggleLoop() { loopEnabled.toggle() }
    func toggleShuffle() { shuffleEnabled.toggle() }

    func clearCurrentTrack() {
        stop()
        currentTrack = nil
        durationSeconds = 0
    }

    func syncCurrentTrack(_ updated: TrackRecord) {
        guard currentTrack?.id == updated.id else { return }
        currentTrack = updated
        updateNowPlayingInfo()
    }

    func updateWebProgress(elapsed: Double, duration: Double) {
        if elapsed.isFinite, elapsed >= 0 { elapsedSeconds = elapsed }
        if duration.isFinite, duration > 0 {
            durationSeconds = duration
            if !isAdPlaying, let trackID = currentTrack?.id {
                onDurationLearned?(trackID, duration)
            }
        }
        if !isAdPlaying, duration.isFinite, duration > 2, elapsed >= duration - 0.8, !didNotifyTrackEnd {
            didNotifyTrackEnd = true
            webView?.evaluateJavaScript("document.querySelector('video')?.pause();")
            onTrackEnded?()
        }
    }

    func updateAdState(isAd: Bool, canSkip: Bool) {
        isAdPlaying = isAd
        canSkipAd = isAd && canSkip
    }
    func startWebProgressPolling() {
        webTimerTask?.cancel()
        guard webView != nil else { return }
        webTimerTask = Task { [weak self] in
            while let self, !Task.isCancelled, self.status == .playing {
                try? await Task.sleep(for: .seconds(1))
                self.pollWebMediaState()
            }
        }
    }

    func stopCurrentAdapters() {
        webTimerTask?.cancel()
        webTimerTask = nil
        if let obs = timeObserver {
            avPlayer?.removeTimeObserver(obs)
            timeObserver = nil
        }
        if let endObs = endObserver {
            NotificationCenter.default.removeObserver(endObs)
            endObserver = nil
        }
        avPlayer?.pause()
        avPlayer = nil
        activeSecurityScopedURL?.stopAccessingSecurityScopedResource()
        activeSecurityScopedURL = nil
        webView?.loadHTMLString("", baseURL: nil)
    }
}
