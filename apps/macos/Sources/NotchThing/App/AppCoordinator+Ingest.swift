import AppKit
import UniformTypeIdentifiers

/// Everything that arrives by drop or paste: songs go to the library, the rest to a plugin that takes it.
extension AppCoordinator {
    struct IngestBatchResult {
        let folder: String
        var added: [TrackRecord] = []
        var duplicates: [TrackRecord] = []
        var routed: [(plugin: String, item: String)] = []
        var firstErrorReason: String?
    }

    func pasteFromClipboard() {
        let content = NotchDropLoader.content(from: .general)
        guard !content.isEmpty else {
            showErrorToast(
                "Nothing to paste",
                pluginRuntime.musicEnabled ? "Copy a link, a song or some text first." : "Copy a link or some text first."
            )
            return
        }
        Task { await ingest(content, to: .folder(LibraryStore.defaultFolder)) }
    }

    func ingest(_ dropped: DroppedContent, to destination: DropDestination) async {
        var folder = LibraryStore.defaultFolder
        var pluginId: String?
        switch destination {
        case .folder(let name): folder = name
        case .plugin(let id): pluginId = id
        }
        let toLibrary = pluginId == nil && pluginRuntime.musicEnabled
        let content = toLibrary ? await NotchDropLoader.songs(in: dropped) : dropped
        TraceLog.write("Drop", "ingest count=\(content.urls.count) text=\(content.text != nil)")
        var result = IngestBatchResult(folder: folder)
        var resolvable: [(source: TrackSource, url: URL)] = []
        if let text = content.text {
            route(pluginRuntime.routeTextDropPluginName(text, to: pluginId), text.components(separatedBy: .newlines)[0], into: &result)
        }
        for url in content.urls {
            if toLibrary {
                switch DropParser.parse(url: url) {
                case .track(let source, let cleanURL):
                    resolvable.append((source, cleanURL)); continue
                case .playlist(let source, let cleanURL, let isMix):
                    resolvable.append((source, Self.resolvedPlaylistURL(cleanURL, source: source, isInfiniteMix: isMix))); continue
                case .unsupported: break
                }
            }
            route(pluginRuntime.routeDropPluginName(url: url, to: pluginId), Self.shortName(of: url), into: &result)
        }
        if !resolvable.isEmpty {
            let hint = resolvable.count == 1 ? (resolvable[0].url.host ?? resolvable[0].url.lastPathComponent) : "\(resolvable.count) songs"
            notchController.showToast(title: "Fetching track info…", subtitle: hint, kind: .resolving, showPlayAction: false)
            await addSongs(resolvable, to: folder, result: &result)
        }
        finalizeIngest(result)
    }

    private func route(_ pluginName: String?, _ item: String, into result: inout IngestBatchResult) {
        if let pluginName {
            result.routed.append((pluginName, item))
        } else if result.firstErrorReason == nil {
            result.firstErrorReason = pluginRuntime.musicEnabled
                ? "Only songs can be saved with the plugins you have on."
                : "None of the plugins you have on takes this."
        }
    }

    private func addSongs(_ songs: [(source: TrackSource, url: URL)], to folder: String, result: inout IngestBatchResult) async {
        typealias Prepared = (index: Int, meta: ResolvedMetadata, bookmark: Data?)
        var prepared: [Int: Prepared] = [:]
        for start in stride(from: 0, to: songs.count, by: 4) {
            await withTaskGroup(of: Prepared.self) { group in
                for index in start..<min(start + 4, songs.count) {
                    let song = songs[index]
                    group.addTask {
                        let meta = await MetadataResolver.resolve(url: song.url, source: song.source)
                        return (index, meta, song.source == .local ? BookmarkStore.createBookmark(for: song.url) : nil)
                    }
                }
                for await item in group { prepared[item.index] = item }
            }
        }
        for (index, song) in songs.enumerated() {
            guard let item = prepared[index] else { continue }
            switch library.addTrack(
                title: item.meta.title, artist: item.meta.artist, source: song.source, url: song.url,
                durationSeconds: item.meta.durationSeconds, artworkURLString: item.meta.artworkURLString,
                bookmarkData: item.bookmark, folderName: folder
            ) {
            case .added(let track): result.added.append(track)
            case .duplicate(let existing): result.duplicates.append(existing)
            }
        }
    }

    private func finalizeIngest(_ result: IngestBatchResult) {
        let isIdle = playback.currentTrack == nil || playback.status == .stopped
        if isIdle, let song = result.added.first ?? (result.routed.isEmpty ? result.duplicates.first : nil) { playback.play(song) }
        let toast = IngestToast(result, isIdle: isIdle)
        notchController.showToast(
            title: toast.title, subtitle: toast.subtitle, track: toast.track, kind: toast.kind, showPlayAction: toast.offersPlay
        )
    }

    static func resolvedPlaylistURL(_ url: URL, source: TrackSource, isInfiniteMix: Bool) -> URL {
        if isInfiniteMix, source == .youtube, let vid = DropParser.youtubeVideoID(from: url),
           let single = URL(string: "https://www.youtube.com/watch?v=\(vid)") {
            return single
        }
        return url
    }

    /// "example.com/article" for a link, the file name for a file.
    static func shortName(of url: URL) -> String {
        guard !url.isFileURL, let host = url.host else { return url.lastPathComponent }
        return (host.hasPrefix("www.") ? String(host.dropFirst(4)) : host) + (url.path == "/" ? "" : url.path)
    }

    /// Asks where a moved file is now and points the same library entry at it.
    func locateFile(for track: TrackRecord) {
        playback.cancelErrorAdvance()
        let panel = NSOpenPanel()
        panel.message = "Choose where \"\(track.title)\" is now"
        panel.prompt = "Use This File"
        panel.allowedContentTypes = [.audio]
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let picked = panel.url else { return }
        guard case .track(.local, let url) = DropParser.parse(url: picked) else {
            showErrorToast("Can't use this file", "Choose an audio file without copy protection.")
            return
        }
        relocate(track, to: url)
    }

    private func relocate(_ track: TrackRecord, to url: URL) {
        BookmarkStore.markFound(track.id)
        guard let updated = library.relocate(track, to: url, bookmarkData: BookmarkStore.createBookmark(for: url)) else {
            showErrorToast("Already in your library", "Another song uses this file.")
            Task { await BookmarkStore.refreshHealth(for: library.tracks) }
            return
        }
        guard playback.currentTrack?.id == updated.id else { return }
        playback.syncCurrentTrack(updated)
        if playback.errorMessage != nil { playback.play(updated) }
    }
}

/// What the notch says after a drop or paste.
struct IngestToast: Equatable {
    var title: String
    var subtitle: String?
    var track: TrackRecord?
    var kind: NotchToastKind
    var offersPlay = false

    init(_ result: AppCoordinator.IngestBatchResult, isIdle: Bool) {
        let songs = result.added.count + result.duplicates.count
        let pluginNames = Set(result.routed.map(\.plugin))
        let place = pluginNames.count == 1 ? pluginNames.first ?? "" : "your plugins"
        if songs == 1, result.routed.isEmpty, let song = result.added.first ?? result.duplicates.first {
            let isNew = !result.added.isEmpty
            let message = isNew ? "saved to \(result.folder)" : "already in your library"
            title = isIdle ? "Now playing · \(message)" : message.prefix(1).uppercased() + message.dropFirst()
            subtitle = song.title
            track = song
            kind = isNew ? .success : .duplicate
            offersPlay = !isIdle
        } else if !result.added.isEmpty {
            title = "Saved \(Self.count(result.added.count, "song")) to \(result.folder)"
            let rest = [
                result.routed.isEmpty ? nil : "\(result.routed.count) saved to \(place)",
                result.duplicates.isEmpty ? nil : "\(result.duplicates.count) already there"
            ].compactMap { $0 }
            subtitle = rest.isEmpty ? nil : rest.joined(separator: " · ")
            kind = .batch(count: result.added.count)
        } else if !result.routed.isEmpty {
            title = "Saved to \(place)"
            subtitle = result.routed.count == 1 ? result.routed[0].item : Self.count(result.routed.count, "item")
            kind = .success
        } else if !result.duplicates.isEmpty {
            title = "Already in your library"
            subtitle = Self.count(result.duplicates.count, "song")
            kind = .duplicate
        } else {
            title = "Can't save this"
            subtitle = result.firstErrorReason
            kind = .error
        }
    }

    private static func count(_ n: Int, _ word: String) -> String { "\(n) \(word)\(n == 1 ? "" : "s")" }
}
