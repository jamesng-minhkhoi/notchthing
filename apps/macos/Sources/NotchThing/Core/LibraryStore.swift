import Foundation
import Observation

enum LibraryAddResult: Equatable {
    case added(TrackRecord)
    case duplicate(existing: TrackRecord)
    case freeCapReached
}

private struct LibrarySnapshot: Codable {
    var tracks: [TrackRecord]
    var folders: [FolderRecord]
}

@Observable
final class LibraryStore {
    static let freeTrackLimit = 35
    static let defaultFolder = "Inbox"

    private let storageURL: URL?
    private(set) var tracks: [TrackRecord] = []
    private(set) var folders: [FolderRecord] = []
    private(set) var isPro: Bool = false
    private(set) var recentlyDeleted: TrackRecord?
    private(set) var hasCorruptBackup: Bool = false
    private var preventOverwriteDueToUnbackedCorruptFile: Bool = false

    init(storageURL: URL? = LibraryStore.defaultStorageURL(), isPro: Bool = false) {
        self.storageURL = storageURL
        self.isPro = isPro
        load()
    }

    static func defaultStorageURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent("NotchThing", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let target = dir.appendingPathComponent("library.json")
        let legacy = base.appendingPathComponent("NotchPlayer/library.json")
        if !FileManager.default.fileExists(atPath: target.path),
           FileManager.default.fileExists(atPath: legacy.path) {
            try? FileManager.default.copyItem(at: legacy, to: target)
        }
        return target
    }

    func setPro(_ unlocked: Bool) {
        isPro = unlocked
    }

    func addTrack(
        title: String,
        artist: String,
        source: TrackSource,
        url: URL,
        durationSeconds: Double? = nil,
        artworkURLString: String? = nil,
        bookmarkData: Data? = nil,
        folderName: String = LibraryStore.defaultFolder,
        allowDuplicate: Bool = false
    ) -> LibraryAddResult {
        let canonical = DropParser.canonicalKey(for: url, source: source)
        if !allowDuplicate, let existing = tracks.first(where: { $0.canonicalID == canonical }) {
            return .duplicate(existing: existing)
        }
        if !isPro && tracks.count >= Self.freeTrackLimit {
            return .freeCapReached
        }
        let targetFolder = isPro ? folderName : Self.defaultFolder
        let record = TrackRecord(
            title: title,
            artist: artist,
            source: source,
            urlString: url.absoluteString,
            canonicalID: canonical,
            durationSeconds: durationSeconds,
            artworkURLString: artworkURLString,
            bookmarkData: bookmarkData,
            folderName: targetFolder
        )
        tracks.insert(record, at: 0)
        save()
        return .added(record)
    }

    func removeTrack(_ track: TrackRecord) {
        guard let idx = tracks.firstIndex(where: { $0.id == track.id }) else { return }
        recentlyDeleted = tracks[idx]
        tracks.remove(at: idx)
        save()
    }

    func undoLastDelete() {
        guard let deleted = recentlyDeleted else { return }
        if !isPro && tracks.count >= Self.freeTrackLimit { return }
        recentlyDeleted = nil
        if tracks.contains(where: { $0.canonicalID == deleted.canonicalID }) { return }
        tracks.insert(deleted, at: 0)
        save()
    }

    func toggleFavorite(_ track: TrackRecord) {
        guard let idx = tracks.firstIndex(where: { $0.id == track.id }) else { return }
        tracks[idx].isFavorite.toggle()
        save()
    }

    func moveTrack(_ track: TrackRecord, toFolder folderName: String) {
        guard isPro, let idx = tracks.firstIndex(where: { $0.id == track.id }) else { return }
        tracks[idx].folderName = folderName
        save()
    }

    @discardableResult
    func createFolder(named rawName: String) -> FolderRecord? {
        guard isPro else { return nil }
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        let reserved = [Self.defaultFolder, "All", "Up Next", "Favorites"]
        guard !name.isEmpty, !reserved.contains(name), !folders.contains(where: { $0.name == name }) else {
            return nil
        }
        let folder = FolderRecord(name: name, sortOrder: folders.count)
        folders.append(folder)
        save()
        return folder
    }

    func deleteFolderNonDestructively(_ folder: FolderRecord) {
        for idx in tracks.indices where tracks[idx].folderName == folder.name {
            tracks[idx].folderName = Self.defaultFolder
        }
        folders.removeAll { $0.id == folder.id }
        save()
    }

    static func normalizeTag(_ raw: String) -> String? {
        let stripped = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
            .lowercased()
        guard !stripped.isEmpty else { return nil }
        return String(stripped.prefix(32))
    }

    func addTag(_ raw: String, to track: TrackRecord) {
        guard isPro, let tag = Self.normalizeTag(raw),
              let idx = tracks.firstIndex(where: { $0.id == track.id }),
              !tracks[idx].tags.contains(tag) else { return }
        tracks[idx].tags.append(tag)
        save()
    }

    private func load() {
        guard let url = storageURL, let data = try? Data(contentsOf: url), !data.isEmpty else { return }
        do {
            let snap = try JSONDecoder().decode(LibrarySnapshot.self, from: data)
            tracks = snap.tracks
            folders = snap.folders
        } catch {
            let backupName = "library.corrupt.\(Int(Date().timeIntervalSince1970)).json"
            let backupURL = url.deletingLastPathComponent().appendingPathComponent(backupName)
            do {
                try FileManager.default.copyItem(at: url, to: backupURL)
                hasCorruptBackup = true
            } catch {
                preventOverwriteDueToUnbackedCorruptFile = true
            }
        }
    }

    private func save() {
        guard !preventOverwriteDueToUnbackedCorruptFile,
              let url = storageURL,
              let data = try? JSONEncoder().encode(LibrarySnapshot(tracks: tracks, folders: folders)) else { return }
        try? data.write(to: url, options: [.atomic])
    }
}

extension LibraryStore {

    func filteredTracks(query: String, folder: String?, tag: String?, favoritesOnly: Bool = false) -> [TrackRecord] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return tracks.filter { track in
            if favoritesOnly && !track.isFavorite { return false }
            if let folder, folder != "All", track.folderName != folder { return false }
            if let tag, !track.tags.contains(tag) { return false }
            if q.isEmpty { return true }
            if q.hasPrefix("#") {
                let tagQuery = String(q.dropFirst())
                return track.tags.contains { $0.contains(tagQuery) }
            }
            return track.title.lowercased().contains(q)
                || track.artist.lowercased().contains(q)
                || track.folderName.lowercased().contains(q)
                || track.source.rawValue.lowercased().contains(q)
                || track.tags.contains { $0.contains(q) }
        }
    }

    var upNextQueue: [TrackRecord] {
        tracks.filter { $0.queueOrder != nil }
            .sorted { ($0.queueOrder ?? 0) < ($1.queueOrder ?? 0) }
    }

    func enqueueNext(_ track: TrackRecord) {
        guard let idx = tracks.firstIndex(where: { $0.id == track.id }) else { return }
        let minOrder = (upNextQueue.first?.queueOrder ?? 0) - 1
        tracks[idx].queueOrder = minOrder
        save()
    }

    func popNextQueuedTrack() -> TrackRecord? {
        guard let first = upNextQueue.first,
              let idx = tracks.firstIndex(where: { $0.id == first.id }) else { return nil }
        tracks[idx].queueOrder = nil
        save()
        return tracks[idx]
    }

    func updateDuration(for trackID: UUID, seconds: Double) {
        guard seconds.isFinite, seconds > 1,
              let idx = tracks.firstIndex(where: { $0.id == trackID }) else { return }
        let existing = tracks[idx].durationSeconds ?? 0
        if abs(existing - seconds) > 1 {
            tracks[idx].durationSeconds = seconds
            save()
        }
    }

    func moveQueueItem(fromOffsets: IndexSet, toOffset: Int) {
        var queue = upNextQueue
        queue.move(fromOffsets: fromOffsets, toOffset: toOffset)
        for (order, item) in queue.enumerated() {
            if let idx = tracks.firstIndex(where: { $0.id == item.id }) {
                tracks[idx].queueOrder = order
            }
        }
        save()
    }

    func reorderTrack(movingID: UUID, toTargetID: UUID, inUpNext: Bool) {
        guard movingID != toTargetID else { return }
        if inUpNext {
            var queue = upNextQueue
            guard let fromIdx = queue.firstIndex(where: { $0.id == movingID }),
                  let toIdx = queue.firstIndex(where: { $0.id == toTargetID }) else { return }
            let moved = queue.remove(at: fromIdx)
            queue.insert(moved, at: toIdx)
            for (order, item) in queue.enumerated() {
                if let idx = tracks.firstIndex(where: { $0.id == item.id }) {
                    tracks[idx].queueOrder = order
                }
            }
        } else {
            guard let fromIdx = tracks.firstIndex(where: { $0.id == movingID }),
                  let toIdx = tracks.firstIndex(where: { $0.id == toTargetID }) else { return }
            let moved = tracks.remove(at: fromIdx)
            tracks.insert(moved, at: toIdx)
        }
        save()
    }
}
