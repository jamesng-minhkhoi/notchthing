import AppKit

/// A music app NotchThing can show and control while nothing of its own is playing.
nonisolated enum ExternalPlayer: String, CaseIterable, Sendable {
    case music = "Music"
    case spotify = "Spotify"

    enum Command: String, Sendable {
        case playPause = "playpause"
        case next = "next track"
        case previous = "previous track"
    }

    var bundleID: String {
        switch self {
        case .music: "com.apple.Music"
        case .spotify: "com.spotify.client"
        }
    }

    var isRunning: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).isEmpty
    }

    private var appURL: URL? { NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) }

    var icon: NSImage? { appURL.map { NSWorkspace.shared.icon(forFile: $0.path) } }

    func open() {
        guard let appURL else { return }
        NSWorkspace.shared.openApplication(at: appURL, configuration: NSWorkspace.OpenConfiguration())
    }
}

nonisolated struct ExternalNowPlaying: Equatable, Sendable {
    let player: ExternalPlayer
    let title: String
    let artist: String
    var isPaused = false
}

nonisolated enum ExternalMediaBridge {
    /// The first of `players` that is playing, else `kept` if it still has a paused song.
    /// Blocks on AppleScript, so call it off the main thread.
    static func poll(_ players: [ExternalPlayer], keepingPaused kept: ExternalPlayer? = nil) -> ExternalNowPlaying? {
        let found = players.compactMap(nowPlaying)
        return found.first { !$0.isPaused } ?? found.first { $0.player == kept }
    }

    private static func nowPlaying(_ player: ExternalPlayer) -> ExternalNowPlaying? {
        let script = """
        tell application "\(player.rawValue)"
            if player state is stopped then return ""
            set mode to "paused"
            if player state is playing then set mode to "playing"
            return mode & "|||" & (name of current track) & "|||" & (artist of current track)
        end tell
        """
        guard let raw = runOsascript(script) else { return nil }
        let parts = raw.components(separatedBy: "|||").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard parts.count == 3, !parts[1].isEmpty else { return nil }
        return ExternalNowPlaying(player: player, title: parts[1], artist: parts[2], isPaused: parts[0] == "paused")
    }

    static func send(_ command: ExternalPlayer.Command, to player: ExternalPlayer) {
        _ = runOsascript("tell application \"\(player.rawValue)\" to \(command.rawValue)")
    }

    private static func runOsascript(_ script: String) -> String? {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        proc.arguments = ["-e", script]
        let out = Pipe()
        proc.standardOutput = out
        proc.standardError = Pipe()
        guard (try? proc.run()) != nil else { return nil }
        proc.waitUntilExit()
        guard proc.terminationStatus == 0 else { return nil }
        return String(data: out.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

extension PlaybackEngine {
    var isMirroring: Bool { status == .mirroringExternal }

    /// Whether the play button should offer Pause: something is audible, here or in the app being mirrored.
    var showsPause: Bool { isMirroring ? !isExternalPaused : isPlaying }

    func updateExternalMirror(title: String?, artist: String?, isExternalPlaying: Bool, player: ExternalPlayer = .music, isPaused: Bool = false) {
        // Preemption rule: never hijack if stash is playing or paused; only when stopped
        guard status == .stopped || isMirroring else { return }
        guard isExternalPlaying, let title, !title.isEmpty else {
            clearExternalMirror()
            return
        }
        externalMirrorTitle = title
        externalMirrorArtist = artist
        externalPlayer = player
        isExternalPaused = isPaused
        status = .mirroringExternal
    }

    func clearExternalMirror() {
        externalMirrorTitle = nil
        externalMirrorArtist = nil
        externalPlayer = nil
        isExternalPaused = false
        if isMirroring { status = .stopped }
    }

    /// "Artist · playing in Music", or just where it plays when the app gives no artist.
    var externalSubtitle: String? {
        guard isMirroring, let app = externalPlayer?.rawValue else { return nil }
        let state = isExternalPaused ? "paused in \(app)" : "playing in \(app)"
        guard let artist = externalMirrorArtist, !artist.isEmpty else { return state.prefix(1).uppercased() + state.dropFirst() }
        return "\(artist) · \(state)"
    }

    var errorMessage: String? {
        if case .error(let message) = status { return message }
        return nil
    }

    var isFileMissing: Bool { errorMessage == Self.fileMovedMessage }

    func controlExternalPlayer(_ command: ExternalPlayer.Command) {
        guard isMirroring, let externalPlayer else { return }
        if command == .playPause { isExternalPaused.toggle() }
        externalCommandCount += 1
        onExternalCommand?(command, externalPlayer)
    }
}
