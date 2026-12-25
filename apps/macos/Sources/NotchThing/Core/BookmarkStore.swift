import Foundation

nonisolated private final class BookmarkHealthCache: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [UUID: TrackHealthStatus] = [:]

    func get(_ id: UUID) -> TrackHealthStatus? {
        lock.lock()
        defer { lock.unlock() }
        return storage[id]
    }

    func update(_ updates: [UUID: TrackHealthStatus]) {
        lock.lock()
        defer { lock.unlock() }
        for (id, status) in updates {
            storage[id] = status
        }
    }
}

enum BookmarkStore {
    nonisolated private static let healthCache = BookmarkHealthCache()

    nonisolated static func createBookmark(for url: URL) -> Data? {
        try? url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
    }

    nonisolated static func cachedHealth(for track: TrackRecord) -> TrackHealthStatus {
        guard track.sourceRaw == TrackSource.local.rawValue else { return .ok }
        return healthCache.get(track.id) ?? .ok
    }

    /// For a file the person has just picked, so its row is right at once.
    nonisolated static func markFound(_ id: UUID) { healthCache.update([id: .ok]) }

    static func refreshHealth(for tracks: [TrackRecord]) async {
        let localTracks = tracks.filter { $0.source == .local }
        guard !localTracks.isEmpty else { return }
        await Task.detached(priority: .utility) {
            var updates: [UUID: TrackHealthStatus] = [:]
            for track in localTracks {
                let fallback = URL(string: track.urlString)?.path ?? track.urlString
                let resolved = resolve(bookmarkData: track.bookmarkData, fallbackPath: fallback)
                updates[track.id] = resolved.health
            }
            healthCache.update(updates)
        }.value
    }

    nonisolated static func resolve(bookmarkData: Data?, fallbackPath: String) -> (url: URL?, health: TrackHealthStatus) {
        if let data = bookmarkData {
            var isStale = false
            if let resolved = try? URL(
                resolvingBookmarkData: data,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            ) {
                // In the App Store edition the file can't even be seen until access is opened.
                let isOpen = resolved.startAccessingSecurityScopedResource()
                defer { if isOpen { resolved.stopAccessingSecurityScopedResource() } }
                return checkAccessibility(url: resolved)
            }
        }
        let fallbackURL = URL(fileURLWithPath: fallbackPath)
        return checkAccessibility(url: fallbackURL)
    }

    nonisolated private static func checkAccessibility(url: URL) -> (url: URL?, health: TrackHealthStatus) {
        let fm = FileManager.default
        if fm.isReadableFile(atPath: url.path) {
            return (url, .ok)
        }
        if fm.fileExists(atPath: url.path) {
            return (nil, .tccDenied)
        }
        if url.path.hasPrefix("/Volumes/") {
            let parts = url.pathComponents
            if parts.count >= 3 {
                let volPath = "/Volumes/\(parts[2])"
                if !fm.fileExists(atPath: volPath) {
                    return (nil, .offlineVolume)
                }
            }
        }
        return (nil, .missingFile)
    }
}
