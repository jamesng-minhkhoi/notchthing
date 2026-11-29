import Foundation

enum BookmarkStore {
    static func createBookmark(for url: URL) -> Data? {
        try? url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
    }

    static func resolve(bookmarkData: Data?, fallbackPath: String) -> (url: URL?, health: TrackHealthStatus) {
        if let data = bookmarkData {
            var isStale = false
            if let resolved = try? URL(
                resolvingBookmarkData: data,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            ) {
                return checkAccessibility(url: resolved)
            }
        }
        let fallbackURL = URL(fileURLWithPath: fallbackPath)
        return checkAccessibility(url: fallbackURL)
    }

    private static func checkAccessibility(url: URL) -> (url: URL?, health: TrackHealthStatus) {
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
