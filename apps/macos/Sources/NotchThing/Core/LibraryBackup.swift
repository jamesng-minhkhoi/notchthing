import Foundation

struct BackupTrackDTO: Codable, Sendable {
    let title: String
    let artist: String
    let source: String
    let urlString: String
    let durationSeconds: Double?
    let artworkURLString: String?
    let folderName: String
    let tags: [String]
    let isFavorite: Bool
}

struct LibraryBackupPayload: Codable, Sendable {
    let version: Int
    let exportedAt: Date
    let folders: [String]
    let tracks: [BackupTrackDTO]
}

enum LibraryBackup {
    static func exportJSON(from store: LibraryStore) throws -> Data {
        let payload = LibraryBackupPayload(
            version: 1,
            exportedAt: .now,
            folders: store.folders.map(\.name),
            tracks: store.tracks.map {
                BackupTrackDTO(
                    title: $0.title,
                    artist: $0.artist,
                    source: $0.sourceRaw,
                    urlString: $0.urlString,
                    durationSeconds: $0.durationSeconds,
                    artworkURLString: $0.artworkURLString,
                    folderName: $0.folderName,
                    tags: $0.tags,
                    isFavorite: $0.isFavorite
                )
            }
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(payload)
    }

    static func importJSON(_ data: Data, into store: LibraryStore) throws -> Int {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let payload = try decoder.decode(LibraryBackupPayload.self, from: data)
        for folder in payload.folders {
            _ = store.createFolder(named: folder)
        }
        var imported = 0
        for dto in payload.tracks {
            guard let url = URL(string: dto.urlString),
                  let source = TrackSource(rawValue: dto.source),
                  let validatedURL = validatedImportURL(url, for: source) else { continue }
            if case .added(let track) = store.addTrack(
                title: dto.title,
                artist: dto.artist,
                source: source,
                url: validatedURL,
                durationSeconds: dto.durationSeconds,
                artworkURLString: dto.artworkURLString,
                folderName: dto.folderName
            ) {
                for tag in dto.tags { store.addTag(tag, to: track) }
                if dto.isFavorite { store.toggleFavorite(track) }
                imported += 1
            }
        }
        return imported
    }

    private static func validatedImportURL(_ url: URL, for source: TrackSource) -> URL? {
        if source == .local {
            return url.isFileURL ? url : nil
        }
        switch DropParser.parse(url: url) {
        case .track(let parsedSource, let canonicalURL) where parsedSource == source:
            return canonicalURL
        case .playlist(let parsedSource, let canonicalURL, _) where parsedSource == source:
            return canonicalURL
        default:
            return nil
        }
    }

    static func exportM3U(tracks: [TrackRecord]) -> String {
        var lines = ["#EXTM3U"]
        for track in tracks {
            let dur = Int(track.durationSeconds ?? -1)
            lines.append("#EXTINF:\(dur),\(track.artist) - \(track.title)")
            lines.append(track.urlString)
        }
        return lines.joined(separator: "\n")
    }
}
