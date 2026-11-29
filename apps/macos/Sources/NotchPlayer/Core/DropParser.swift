import Foundation

enum DropParser {
    static let supportedAudioExtensions: Set<String> = [
        "mp3", "m4a", "wav", "flac", "aac", "aiff"
    ]

    static func parse(url: URL) -> ParsedDrop {
        if url.isFileURL {
            let ext = url.pathExtension.lowercased()
            if ext == "m4p" {
                return .unsupported(reason: "Protected or unreadable audio file (.m4p FairPlay DRM)")
            }
            guard supportedAudioExtensions.contains(ext) else {
                return .unsupported(reason: "Unsupported file type .\(ext.isEmpty ? "unknown" : ext)")
            }
            return .track(source: .local, canonicalURL: url.standardizedFileURL)
        }

        if url.scheme?.lowercased() == "spotify" {
            return classifySpotifyURI(url: url)
        }

        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = url.host?.lowercased() else {
            return .unsupported(reason: "Unsupported URL scheme")
        }

        if host.contains("youtube.com") || host == "youtu.be" {
            return classifyYouTube(url: url, host: host)
        }
        if host.contains("open.spotify.com") {
            return classifySpotifyWeb(url: url)
        }
        if host.contains("soundcloud.com") {
            return classifySoundCloud(url: url)
        }
        return .unsupported(reason: "Only YouTube, Spotify, SoundCloud links or local audio files are supported")
    }

    static func parse(text: String) -> ParsedDrop {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed) else {
            return .unsupported(reason: "Invalid URL text")
        }
        return parse(url: url)
    }

    static func canonicalKey(for url: URL, source: TrackSource) -> String {
        switch source {
        case .youtube:
            if let videoID = youtubeVideoID(from: url) {
                return "yt:\(videoID)"
            }
            return "yt:\(url.absoluteString)"
        case .spotify:
            let parts = spotifyParts(from: url)
            if let kind = parts.kind, let itemID = parts.id {
                return "sp:\(kind):\(itemID)"
            }
            return "sp:\(url.absoluteString)"
        case .soundcloud:
            var comps = URLComponents(url: url, resolvingAgainstBaseURL: false)
            comps?.query = nil
            comps?.fragment = nil
            return "sc:\(comps?.string ?? url.absoluteString)"
        case .local:
            return "file:\(url.standardizedFileURL.path)"
        }
    }

    static func youtubeVideoID(from url: URL) -> String? {
        let host = url.host?.lowercased() ?? ""
        if host == "youtu.be" {
            let id = url.pathComponents.dropFirst().first
            return (id?.isEmpty == false) ? id : nil
        }
        let pathParts = url.pathComponents.filter { $0 != "/" }
        if pathParts.first == "shorts", pathParts.count >= 2 {
            return pathParts[1]
        }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        return items.first(where: { $0.name == "v" })?.value
    }

    private static func classifyYouTube(url: URL, host: String) -> ParsedDrop {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let listID = items.first(where: { $0.name == "list" })?.value
        let isInfinite = listID?.hasPrefix("RD") == true
        let hasVideo = youtubeVideoID(from: url) != nil

        if url.path.lowercased().contains("/playlist"), listID != nil {
            return .playlist(source: .youtube, canonicalURL: url, isInfiniteMix: isInfinite)
        }
        if hasVideo, let listID, !listID.isEmpty {
            return .playlist(source: .youtube, canonicalURL: url, isInfiniteMix: isInfinite)
        }
        if let videoID = youtubeVideoID(from: url),
           let clean = URL(string: "https://www.youtube.com/watch?v=\(videoID)") {
            return .track(source: .youtube, canonicalURL: clean)
        }
        if host == "youtu.be" && !url.lastPathComponent.isEmpty {
            return .track(source: .youtube, canonicalURL: url)
        }
        return .unsupported(reason: "Unrecognized YouTube URL")
    }

    private static func classifySpotifyURI(url: URL) -> ParsedDrop {
        let parts = spotifyParts(from: url)
        guard let kind = parts.kind, let itemID = parts.id,
              let webURL = URL(string: "https://open.spotify.com/\(kind)/\(itemID)") else {
            return .unsupported(reason: "Unrecognized Spotify URI")
        }
        return classifySpotifyWeb(url: webURL)
    }

    private static func classifySpotifyWeb(url: URL) -> ParsedDrop {
        let parts = spotifyParts(from: url)
        guard let kind = parts.kind, let itemID = parts.id,
              let clean = URL(string: "https://open.spotify.com/\(kind)/\(itemID)") else {
            return .unsupported(reason: "Unrecognized Spotify URL")
        }
        switch kind {
        case "track", "episode":
            return .track(source: .spotify, canonicalURL: clean)
        case "playlist", "album":
            return .playlist(source: .spotify, canonicalURL: clean, isInfiniteMix: false)
        default:
            return .unsupported(reason: "Unsupported Spotify link type")
        }
    }

    private static func spotifyParts(from url: URL) -> (kind: String?, id: String?) {
        if url.scheme?.lowercased() == "spotify" {
            let comps = url.absoluteString.replacingOccurrences(of: "spotify:", with: "").split(separator: ":")
            guard comps.count >= 2 else { return (nil, nil) }
            return (String(comps[0]).lowercased(), String(comps[1]))
        }
        let segments = url.pathComponents.filter { $0 != "/" }
        guard segments.count >= 2 else { return (nil, nil) }
        return (segments[0].lowercased(), segments[1])
    }

    private static func classifySoundCloud(url: URL) -> ParsedDrop {
        let segments = url.pathComponents.filter { $0 != "/" }
        guard segments.count >= 2 else {
            return .unsupported(reason: "Unrecognized SoundCloud URL")
        }
        var comps = URLComponents(url: url, resolvingAgainstBaseURL: false)
        comps?.query = nil
        comps?.fragment = nil
        let clean = comps?.url ?? url
        if segments.contains("sets") {
            return .playlist(source: .soundcloud, canonicalURL: clean, isInfiniteMix: false)
        }
        return .track(source: .soundcloud, canonicalURL: clean)
    }
}
