import AVFoundation
import Foundation

struct ResolvedMetadata: Sendable {
    let title: String
    let artist: String
    let durationSeconds: Double?
    let artworkURLString: String?
}

enum MetadataResolver {
    static func resolve(url: URL, source: TrackSource) async -> ResolvedMetadata {
        switch source {
        case .local:
            return await resolveLocal(url: url)
        case .youtube, .spotify, .soundcloud:
            return await resolveOEmbed(url: url, source: source)
        }
    }

    private static func resolveLocal(url: URL) async -> ResolvedMetadata {
        let asset = AVURLAsset(url: url)
        let fallbackTitle = url.deletingPathExtension().lastPathComponent
        var title = fallbackTitle
        var artist = "Local File"

        if let metadata = try? await asset.load(.commonMetadata) {
            for item in metadata {
                guard let key = item.commonKey else { continue }
                if key == .commonKeyTitle, let val = try? await item.load(.stringValue), !val.isEmpty {
                    title = val
                } else if key == .commonKeyArtist, let val = try? await item.load(.stringValue), !val.isEmpty {
                    artist = val
                }
            }
        }
        let duration = try? await asset.load(.duration).seconds
        let validDuration = (duration?.isFinite == true && (duration ?? 0) > 0) ? duration : nil
        return ResolvedMetadata(title: title, artist: artist, durationSeconds: validDuration, artworkURLString: nil)
    }

    private static func resolveOEmbed(url: URL, source: TrackSource) async -> ResolvedMetadata {
        guard let endpoint = oEmbedEndpoint(for: url, source: source) else {
            return ResolvedMetadata(title: url.lastPathComponent, artist: source.rawValue, durationSeconds: nil, artworkURLString: nil)
        }
        var req = URLRequest(url: endpoint)
        req.timeoutInterval = 8
        guard let (data, response) = try? await URLSession.shared.data(for: req),
              let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return ResolvedMetadata(title: url.lastPathComponent, artist: source.rawValue, durationSeconds: nil, artworkURLString: nil)
        }
        let title = (json["title"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? url.lastPathComponent
        let author = (json["author_name"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? source.rawValue
        let thumb = json["thumbnail_url"] as? String
        return ResolvedMetadata(title: title, artist: author, durationSeconds: nil, artworkURLString: thumb)
    }

    private static func oEmbedEndpoint(for url: URL, source: TrackSource) -> URL? {
        guard let encoded = url.absoluteString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            return nil
        }
        switch source {
        case .youtube:
            return URL(string: "https://www.youtube.com/oembed?url=\(encoded)&format=json")
        case .spotify:
            return URL(string: "https://open.spotify.com/oembed?url=\(encoded)")
        case .soundcloud:
            return URL(string: "https://soundcloud.com/oembed?format=json&url=\(encoded)")
        case .local:
            return nil
        }
    }
}
