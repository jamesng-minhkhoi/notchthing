import AVFoundation
import Foundation
import MediaPlayer
import WebKit

final class WebPlaybackDelegate: NSObject, WKNavigationDelegate {
    private(set) weak var engine: PlaybackEngine?
    init(engine: PlaybackEngine) { self.engine = engine }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation?) {
        TraceLog.write("WKWebView", "didFinish url=\(webView.url?.absoluteString ?? "nil")")
        #if !APPSTORE
        probe(webView)
        #endif
        // A pause that came before the page could hear it.
        if engine?.status == .paused { engine?.pauseWeb() }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation?, withError error: Error) {
        handleNavigationFailure(error, label: "didFail")
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation?, withError error: Error) {
        handleNavigationFailure(error, label: "didFailProvisional")
    }

    private func handleNavigationFailure(_ error: Error, label: String) {
        if (error as NSError).code == NSURLErrorCancelled { return }
        let expectedGen = engine?.playbackGeneration
        TraceLog.write("WKWebView", "\(label) error=\(error.localizedDescription)")
        MainActor.assumeIsolated {
            guard let engine, let expectedGen, engine.playbackGeneration == expectedGen else { return }
            engine.markError(error.localizedDescription)
        }
    }
}

extension PlaybackEngine {
    func playLocal(_ track: TrackRecord) {
        let fallback = URL(string: track.urlString)?.path ?? track.urlString
        let resolved = BookmarkStore.resolve(bookmarkData: track.bookmarkData, fallbackPath: fallback)
        guard let fileURL = resolved.url else {
            markError(resolved.health == .tccDenied ? "Folder access needed" : Self.fileMovedMessage)
            return
        }
        if fileURL.startAccessingSecurityScopedResource() {
            activeSecurityScopedURL = fileURL
        }
        let item = AVPlayerItem(url: fileURL)
        let player = AVPlayer(playerItem: item)
        self.avPlayer = player
        attachLocalObservers(to: player, item: item)
        player.play()
        player.rate = Float(playbackSpeed)
        markPlaying()
    }

    private func attachLocalObservers(to player: AVPlayer, item: AVPlayerItem) {
        let expectedGen = playbackGeneration
        let interval = CMTime(seconds: 0.2, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self, weak player] time in
            MainActor.assumeIsolated {
                guard let self, self.playbackGeneration == expectedGen else { return }
                if player?.currentItem?.status == .failed {
                    self.markError("Playback failed")
                    return
                }
                let el = time.seconds.isFinite ? time.seconds : 0
                let dur = player?.currentItem?.duration.seconds ?? 0
                self.updateWebProgress(elapsed: el, duration: dur.isFinite ? dur : 0)
            }
        }
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.playbackGeneration == expectedGen, !self.didNotifyTrackEnd else { return }
                self.didNotifyTrackEnd = true
                self.onTrackEnded?()
            }
        }
        failedObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemFailedToPlayToEndTime, object: item, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.playbackGeneration == expectedGen else { return }
                self.markError("Playback failed")
            }
        }
        itemStatusObserver = item.observe(\.status, options: [.initial, .new]) { [weak self] observedItem, _ in
            guard observedItem.status == .failed else { return }
            Task { @MainActor [weak self] in
                guard let self, self.playbackGeneration == expectedGen else { return }
                self.markError("Playback failed")
            }
        }
    }

    func playSpotifyBridge(_ track: TrackRecord) {
        guard let parts = Self.spotifyParts(from: track.urlString) else {
            markError("30s Preview · Open in Spotify")
            return
        }
        let spotifyURI = "spotify:\(parts.kind):\(parts.id)"
        let expectedGen = playbackGeneration
        Task.detached(priority: .userInitiated) { [weak self] in
            let status = Self.runOsascript(arguments: [
                "-e", "on run argv",
                "-e", "tell application \"Spotify\" to play track (item 1 of argv)",
                "-e", "end run",
                spotifyURI
            ])
            await MainActor.run { [weak self] in
                guard let self, self.playbackGeneration == expectedGen,
                      self.status == .loading || self.status == .playing else { return }
                if status == 0 {
                    self.isSpotifyDesktopActive = true
                    TraceLog.write("Spotify", "osascript played uri=\(spotifyURI)")
                    self.markPlaying()
                    return
                }
                self.isSpotifyDesktopActive = false
                TraceLog.write("Spotify", "osascript failed status=\(status)")
                if let url = URL(string: "https://open.spotify.com/embed/\(parts.kind)/\(parts.id)") {
                    TraceLog.write("Spotify", "loading embed fallback=\(url.absoluteString)")
                    self.ensureWebView().load(URLRequest(url: url))
                    self.markPlaying()
                } else {
                    self.markError("30s Preview · Open in Spotify")
                }
            }
        }
    }

    func pauseSpotifyDesktop() { runSpotifyCommand("pause") }
    func resumeSpotifyDesktop() { runSpotifyCommand("play") }

    private func runSpotifyCommand(_ verb: String) {
        Task.detached(priority: .userInitiated) {
            _ = Self.runOsascript(arguments: ["-e", "tell application \"Spotify\" to if it is running then \(verb)"])
        }
    }

    nonisolated private static func runOsascript(arguments: [String]) -> Int32 {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus
        } catch {
            return -1
        }
    }

    private static func spotifyParts(from urlString: String) -> (kind: String, id: String)? {
        guard let url = URL(string: urlString),
              url.scheme?.lowercased() == "spotify" || url.host?.lowercased() == "open.spotify.com" else {
            return nil
        }
        let raw = DropParser.spotifyParts(from: url)
        guard let kind = raw.kind, let itemID = raw.id else { return nil }
        let candidate = "spotify:\(kind):\(itemID)"
        guard candidate.range(
            of: "^spotify:(track|album|playlist|episode|show):[A-Za-z0-9]+$",
            options: .regularExpression
        ) != nil else { return nil }
        return (kind, itemID)
    }

    static func spotifyURI(from urlString: String) -> String? {
        guard let parts = spotifyParts(from: urlString) else { return nil }
        return "spotify:\(parts.kind):\(parts.id)"
    }

    func pollWebMediaState() {
        guard let webView else { return }
        let expectedGen = playbackGeneration
        webView.evaluateJavaScript(Self.pollScript) { [weak self] res, _ in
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
                if let err = dict["e"] as? String, !err.isEmpty { self.markError(err); return }
                self.updateAdState(isAd: isAd, canSkip: canSkip)
                self.updateWebProgress(elapsed: elapsed, duration: dur)
            }
        }
    }

    func setupRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        remoteCommandTokens = [
            bindRemote(center.togglePlayPauseCommand) { $0.togglePlayPause() },
            bindRemote(center.playCommand) { $0.resume() },
            bindRemote(center.pauseCommand) { $0.pause() },
            bindRemote(center.nextTrackCommand) { $0.onRemoteSkip?(true) },
            bindRemote(center.previousTrackCommand) { $0.onRemoteSkip?(false) },
            (center.changePlaybackPositionCommand, center.changePlaybackPositionCommand.addTarget { [weak self] event in
                guard let pos = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
                Self.dispatchRemoteAction(self) { $0.seek(to: pos.positionTime) }
                return .success
            })
        ]
    }

    private func bindRemote(_ cmd: MPRemoteCommand, _ action: @escaping @MainActor (PlaybackEngine) -> Void) -> (MPRemoteCommand, Any) {
        (cmd, cmd.addTarget { [weak self] _ in
            Self.dispatchRemoteAction(self, action)
            return .success
        })
    }

    nonisolated private static func dispatchRemoteAction(
        _ engine: PlaybackEngine?,
        _ action: @escaping @MainActor (PlaybackEngine) -> Void
    ) {
        guard let engine else { return }
        if Thread.isMainThread { MainActor.assumeIsolated { action(engine) } } else { Task { @MainActor in action(engine) } }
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
