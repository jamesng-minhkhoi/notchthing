import Foundation

enum TrackSource: String, Codable, Sendable, CaseIterable {
    case youtube = "YouTube"
    case spotify = "Spotify"
    case soundcloud = "SoundCloud"
    case local = "Local"
}

enum ParsedDrop: Equatable, Sendable {
    case track(source: TrackSource, canonicalURL: URL)
    case playlist(source: TrackSource, canonicalURL: URL, isInfiniteMix: Bool)
    case unsupported(reason: String)
}

enum TrackHealthStatus: String, Codable, Sendable {
    case ok
    case missingFile
    case tccDenied
    case offlineVolume
    case embedRestricted
}

enum PlaybackStatus: Equatable, Sendable {
    case stopped
    case loading
    case playing
    case paused
    case mirroringExternal
    case error(String)
}

/// What happens when the current song ends.
enum AfterTrack: String, CaseIterable, Sendable {
    case next = "Next"
    case shuffle = "Shuffle"
    case repeatOne = "Repeat"
    case stop = "Stop"
}

enum HUDSubView: Equatable, Sendable {
    case player
    case video
    case output
}

struct FolderRecord: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    var name: String
    var sortOrder: Int
    var createdAt: Date

    init(id: UUID = UUID(), name: String, sortOrder: Int = 0, createdAt: Date = .now) {
        self.id = id
        self.name = name
        self.sortOrder = sortOrder
        self.createdAt = createdAt
    }
}

struct TrackRecord: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    var title: String
    var artist: String
    var sourceRaw: String
    var urlString: String
    var canonicalID: String
    var durationSeconds: Double?
    var artworkURLString: String?
    var bookmarkData: Data?
    var folderName: String
    var tags: [String]
    var isFavorite: Bool
    var queueOrder: Int?
    var createdAt: Date

    var source: TrackSource {
        TrackSource(rawValue: sourceRaw) ?? .local
    }

    init(
        id: UUID = UUID(),
        title: String,
        artist: String,
        source: TrackSource,
        urlString: String,
        canonicalID: String? = nil,
        durationSeconds: Double? = nil,
        artworkURLString: String? = nil,
        bookmarkData: Data? = nil,
        folderName: String = "Inbox",
        tags: [String] = [],
        isFavorite: Bool = false,
        queueOrder: Int? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.artist = artist
        self.sourceRaw = source.rawValue
        self.urlString = urlString
        self.canonicalID = canonicalID ?? urlString
        self.durationSeconds = durationSeconds
        self.artworkURLString = artworkURLString
        self.bookmarkData = bookmarkData
        self.folderName = folderName
        self.tags = tags
        self.isFavorite = isFavorite
        self.queueOrder = queueOrder
        self.createdAt = createdAt
    }
}
