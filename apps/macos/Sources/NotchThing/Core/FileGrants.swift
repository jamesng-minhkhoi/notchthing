import AppKit
import Foundation

/// Remembers files and folders the person handed over (dropped, or picked in a panel), so the App Store edition
/// can still open them after a restart. macOS otherwise takes that access back when the app quits.
final class FileGrants {
    static let shared = FileGrants(
        storageURL: (FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first ?? .temporaryDirectory)
            .appendingPathComponent("NotchThing/file-access.json"),
        isEnabled: Edition.isAppStore
    )

    nonisolated static let limit = 300

    private struct Grant: Codable {
        let path: String
        var bookmark: Data
    }

    private let storageURL: URL
    private let isEnabled: Bool
    private var grants: [Grant] = []
    private var opened: [String: URL] = [:]

    init(storageURL: URL, isEnabled: Bool) {
        self.storageURL = storageURL
        self.isEnabled = isEnabled
    }

    /// Call once at launch, before anything reads a remembered path. Access stays open until the app quits.
    func restore() {
        guard isEnabled, let data = try? Data(contentsOf: storageURL),
              let saved = try? JSONDecoder().decode([Grant].self, from: data) else { return }
        grants = saved
        var changed = false
        for (index, grant) in saved.enumerated() {
            var isStale = false
            guard let url = try? URL(resolvingBookmarkData: grant.bookmark, options: .withSecurityScope, relativeTo: nil, bookmarkDataIsStale: &isStale),
                  url.startAccessingSecurityScopedResource() else { continue }
            opened[grant.path] = url
            if isStale, let fresh = BookmarkStore.createBookmark(for: url) {
                grants[index].bookmark = fresh
                changed = true
            }
        }
        if changed { save() }
    }

    func remember(_ url: URL) {
        guard isEnabled, url.isFileURL, let bookmark = BookmarkStore.createBookmark(for: url) else { return }
        grants.removeAll { $0.path == url.path }
        grants.append(Grant(path: url.path, bookmark: bookmark))
        for old in grants.dropLast(Self.limit) { opened.removeValue(forKey: old.path)?.stopAccessingSecurityScopedResource() }
        grants = grants.suffix(Self.limit)
        save()
    }

    func has(_ url: URL) -> Bool {
        !isEnabled || grants.contains { $0.path == url.path }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(grants) else { return }
        try? FileManager.default.createDirectory(at: storageURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: storageURL, options: .atomic)
    }
}
