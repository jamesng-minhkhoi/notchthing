import AppKit
import SwiftUI
import UniformTypeIdentifiers

@Observable
final class AppCoordinator: NSObject, NSMenuDelegate {
    let licenseManager = LicenseManager()
    let library: LibraryStore
    let playback = PlaybackEngine()
    let pluginRuntime = PluginRuntimeCoordinator()
    let updateManager = UpdateManager()
    let windowState = NotchWindowState()
    let notchController: NotchPanelController
    let spotlightController = SpotlightPanelController()

    var statusItem: NSStatusItem?
    var libraryMenuItem: NSMenuItem?
    var pasteMenuItem: NSMenuItem?
    var hoverMenuItem: NSMenuItem?
    private var settingsWindow: NSWindow?
    let onboardingController = OnboardingWindowController()
    @ObservationIgnored nonisolated(unsafe) var localKeyMonitor: Any?
    @ObservationIgnored nonisolated(unsafe) var globalKeyMonitor: Any?
    @ObservationIgnored nonisolated(unsafe) var externalMirrorTask: Task<Void, Never>?
    @ObservationIgnored nonisolated(unsafe) var sleepObservers: [NSObjectProtocol] = []
    var isSystemSleeping = false

    override init() {
        self.library = LibraryStore(isPro: true)
        self.notchController = NotchPanelController(windowState: windowState)
        super.init()
        self.playback.onDurationLearned = { [weak self] id, seconds in self?.library.updateDuration(for: id, seconds: seconds) }
        self.playback.onTrackEnded = { [weak self] in self?.handleTrackEnded() }
        self.playback.onRemoteSkip = { [weak self] forward in
            guard self?.pluginRuntime.musicEnabled == true else { return }
            self?.skip(forward: forward)
        }
        self.playback.onPlaybackError = { [weak self] in self?.handlePlaybackErrorAutoAdvance() }
        self.updateManager.isPlaybackActive = { [weak playback] in playback?.isPlaying ?? false }
        if pluginRuntime.musicEnabled, let first = library.tracks.first { playback.prime(first) }
    }

    deinit {
        externalMirrorTask?.cancel()
        if let localKeyMonitor { NSEvent.removeMonitor(localKeyMonitor) }
        if let globalKeyMonitor { NSEvent.removeMonitor(globalKeyMonitor) }
        let nc = NSWorkspace.shared.notificationCenter
        for token in sleepObservers { nc.removeObserver(token) }
    }

    func start() {
        NSApp.setActivationPolicy(.accessory)
        AppIconManager.applyOnLaunch()
        pluginRuntime.host.onNotification = { [weak self] event in
            self?.notchController.showToast(title: event.title, subtitle: event.body, kind: .success, showPlayAction: false)
        }
        pluginRuntime.onRequestExpandHUD = { [weak self] in
            guard let self else { return }
            withAnimation(MagnetiteMotion.expand) { self.windowState.isExpanded = true }
            self.notchController.panel?.makeKeyAndOrderFront(nil)
        }
        pluginRuntime.onMusicEnabledChanged = { [weak self] enabled in
            guard let self else { return }
            if enabled {
                if self.playback.currentTrack == nil, let first = self.library.tracks.first {
                    self.playback.prime(first)
                }
            } else {
                self.playback.clearCurrentTrack()
                self.playback.setSubView(.player)
                self.windowState.isInSubView = false
                self.notchController.dockMiniPlayer()
                self.spotlightController.close()
            }
        }
        notchController.onExpand = { [weak self] in _ = self?.pluginRuntime.host.broadcastSystemEvent(name: "hud:open") }
        pluginRuntime.start()
        setupMenuBar()
        showNotchHUD()
        registerHotkeys()
        observeSleepAndStartExternalMirror()
        if onboardingController.shouldShowOnLaunch { openOnboarding() }
    }

    func showNotchHUD() {
        let hud = NotchHUDView(
            windowState: windowState,
            playback: playback,
            library: library,
            pluginRuntime: pluginRuntime,
            onOpenSpotlight: { [weak self] in self?.toggleSpotlight() },
            onOpenPluginStore: { [weak self] in
                self?.openSettings()
                NotificationCenter.default.post(name: Notification.Name("nt.selectPluginsTab"), object: nil)
            },
            onDetachMiniPlayer: { [weak self] in self?.detachMiniPlayer() },
            onHandleDroppedURLs: { [weak self] urls, folder in Task { await self?.ingest(urls: urls, folder: folder) } },
            onDropStarted: { [weak self] folder in
                self?.notchController.showToast(title: "Fetching track info…", subtitle: "Resolving drop · \(folder)", kind: .resolving, showPlayAction: false)
            },
            onDropFailed: { [weak self] reason in
                self?.notchController.showToast(title: "Can't stash this item", subtitle: reason, kind: .error, showPlayAction: false)
            },
            onSwipeSkip: { [weak self] next in self?.skip(forward: next) },
            onHoverChanged: { [weak self] hov in self?.notchController.handleHoverChanged(hov) },
            onCollapse: { [weak self] in self?.notchController.collapseNotch() },
            onDragEntered: { [weak self] in self?.notchController.handleDragEntered() },
            onDragExited: { [weak self] in self?.notchController.handleDragExited() }
        )
        notchController.showNotchPanel(rootView: hud)
    }

    func toggleSpotlight() {
        guard pluginRuntime.musicEnabled else {
            spotlightController.close()
            return
        }
        let view = SpotlightLibraryView(
            library: library,
            playback: playback,
            onImportFiles: { [weak self] in self?.importLocalFiles() },
            onUnlockPro: { [weak self] in self?.openSettings() },
            onClose: { [weak self] in self?.spotlightController.close() },
            onImportBackup: { [weak self] in self?.importLibraryBackup() },
            onExportJSON: { [weak self] in self?.exportJSON() },
            onExportM3U: { [weak self] in self?.exportM3U() }
        )
        spotlightController.toggle(rootView: view)
    }

    func detachMiniPlayer() {
        guard library.isPro else { return }
        let mini = DetachedMiniPlayerView(
            playback: playback,
            onNext: { [weak self] in self?.skip(forward: true) },
            onDock: { [weak self] in self?.notchController.dockMiniPlayer() }
        )
        notchController.showDetachedMiniPlayer(rootView: mini)
    }

    private func showErrorToast(_ title: String, _ subtitle: String) {
        notchController.showToast(title: title, subtitle: subtitle, kind: .error, showPlayAction: false)
    }

    func pasteFromClipboard() {
        guard let str = NSPasteboard.general.string(forType: .string) else {
            showErrorToast(
                "Clipboard is empty",
                pluginRuntime.musicEnabled ? "Copy a YouTube, Spotify, or SoundCloud link" : "Copy a link or text for an enabled plugin"
            )
            return
        }
        if !pluginRuntime.musicEnabled {
            if let pluginName = pluginRuntime.routeClipboardPastePluginName(text: str) {
                notchController.showToast(title: "Stashed in \(pluginName)", subtitle: "Routed via Smart Drop Router", kind: .success, showPlayAction: false)
            } else {
                showErrorToast("Music Stash is disabled", "Enable Music Stash in Settings to stash audio links")
            }
            return
        }
        switch DropParser.parse(text: str) {
        case .track(_, let url), .playlist(_, let url, _):
            notchController.showToast(title: "Fetching track info…", subtitle: url.host ?? LibraryStore.defaultFolder, kind: .resolving, showPlayAction: false)
            Task { await ingest(urls: [url], folder: LibraryStore.defaultFolder) }
        case .unsupported(let reason):
            showErrorToast("Unsupported URL", reason)
        }
    }

    func ingest(urls: [URL], folder: String) async {
        TraceLog.write("Drop", "ingest count=\(urls.count) urls=\(urls.map(\.absoluteString))")
        if !pluginRuntime.musicEnabled {
            var result = IngestBatchResult(total: urls.count, folder: folder)
            for url in urls {
                if let pluginName = pluginRuntime.routeDropPluginName(url: url) {
                    result.routedCount += 1
                    if result.routedPluginName == nil { result.routedPluginName = pluginName }
                } else {
                    result.skipped += 1
                    if result.firstErrorReason == nil { result.firstErrorReason = "Music Stash is disabled" }
                }
            }
            finalizeIngest(result)
            return
        }
        if windowState.toastMessage == nil || windowState.toastKind != .resolving {
            let hostHint = urls.count == 1 ? (urls.first?.host ?? urls.first?.lastPathComponent ?? folder) : "\(urls.count) items"
            notchController.showToast(title: "Fetching track info…", subtitle: "\(hostHint) · \(folder)", kind: .resolving, showPlayAction: false)
        }
        var result = IngestBatchResult(total: urls.count, folder: folder)
        var resolvable: [(index: Int, source: TrackSource, url: URL)] = []
        for (idx, url) in urls.enumerated() {
            switch DropParser.parse(url: url) {
            case .track(let source, let cleanURL):
                resolvable.append((idx, source, cleanURL))
            case .playlist(let source, let cleanURL, let isMix):
                resolvable.append((idx, source, Self.resolvedPlaylistURL(cleanURL, source: source, isInfiniteMix: isMix)))
            case .unsupported(let reason):
                if url.isFileURL, let pluginName = pluginRuntime.routeNonMusicFileDropPluginName(url: url) {
                    result.routedCount += 1
                    if result.routedPluginName == nil { result.routedPluginName = pluginName }
                } else {
                    result.skipped += 1
                    if result.firstErrorReason == nil { result.firstErrorReason = reason }
                }
            }
        }
        typealias Prepared = (index: Int, source: TrackSource, url: URL, meta: ResolvedMetadata, bookmark: Data?)
        var preparedByIndex: [Int: Prepared] = [:]
        var offset = 0
        while offset < resolvable.count {
            let chunk = resolvable[offset..<min(offset + 4, resolvable.count)]
            await withTaskGroup(of: Prepared.self) { group in
                for item in chunk {
                    group.addTask {
                        let meta = await MetadataResolver.resolve(url: item.url, source: item.source)
                        let bookmark = item.source == .local ? BookmarkStore.createBookmark(for: item.url) : nil
                        return (item.index, item.source, item.url, meta, bookmark)
                    }
                }
                for await resolved in group { preparedByIndex[resolved.index] = resolved }
            }
            offset += 4
        }
        for item in resolvable {
            guard let prep = preparedByIndex[item.index] else { continue }
            switch library.addTrack(
                title: prep.meta.title, artist: prep.meta.artist, source: prep.source, url: prep.url,
                durationSeconds: prep.meta.durationSeconds, artworkURLString: prep.meta.artworkURLString,
                bookmarkData: prep.bookmark, folderName: folder
            ) {
            case .added(let track): result.added.append(track)
            case .duplicate(let existing): result.duplicate = existing; result.skipped += 1
            case .freeCapReached:
                if !result.added.isEmpty { finalizeIngest(result) }
                showErrorToast("Free limit reached (35/35)", "Unlock Unlimited Pro in Settings")
                return
            }
        }
        finalizeIngest(result)
    }

    private func handleTrackEnded() {
        if playback.stopAfterCurrentTrack { playback.setStopAfterCurrentTrack(false); playback.stop(); return }
        if playback.loopEnabled, let current = playback.currentTrack { playback.play(current); return }
        if let queued = library.popNextQueuedTrack() { playback.play(queued); return }
        let list = library.tracks
        if !playback.shuffleEnabled, let current = playback.currentTrack,
           let idx = list.firstIndex(where: { $0.id == current.id }), idx >= list.count - 1 {
            playback.stop(); return
        }
        skip(forward: true)
    }

    private func handlePlaybackErrorAutoAdvance() {
        if !library.upNextQueue.isEmpty || library.tracks.count > 1 { skip(forward: true) }
    }

    func skip(forward: Bool) {
        if forward, let queued = library.popNextQueuedTrack() { playback.play(queued); return }
        let list = library.tracks
        guard !list.isEmpty else { return }
        if forward, playback.shuffleEnabled, list.count > 1,
           let picked = list.filter({ $0.id != playback.currentTrack?.id }).randomElement() {
            playback.play(picked); return
        }
        if let current = playback.currentTrack, let idx = list.firstIndex(where: { $0.id == current.id }) {
            let nextIdx = forward ? (idx + 1) % list.count : (idx - 1 + list.count) % list.count
            playback.play(list[nextIdx])
        } else if let first = list.first {
            playback.play(first)
        }
    }

    func importLocalFiles() {
        let panel = NSOpenPanel(); panel.allowsMultipleSelection = true; panel.canChooseDirectories = true; panel.allowedContentTypes = [.audio]
        if panel.runModal() == .OK { Task { await ingest(urls: panel.urls, folder: LibraryStore.defaultFolder) } }
    }

    func importLibraryBackup() {
        let panel = NSOpenPanel(); panel.allowsMultipleSelection = false; panel.canChooseDirectories = false; panel.allowedContentTypes = [.json]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let count = try LibraryBackup.importJSON(try Data(contentsOf: url), into: library)
            notchController.showToast(title: "Backup imported", subtitle: "\(count) track\(count == 1 ? "" : "s") added", kind: .success, showPlayAction: false)
        } catch {
            showErrorToast("Backup import failed", error.localizedDescription)
        }
    }

    func exportJSON() {
        let panel = NSSavePanel(); panel.nameFieldStringValue = "notchthing-backup.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try LibraryBackup.exportJSON(from: library).write(to: url, options: .atomic) } catch {
            showErrorToast("Export failed", error.localizedDescription)
        }
    }

    func exportM3U() {
        let panel = NSSavePanel(); panel.nameFieldStringValue = "notchthing-playlist.m3u"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try LibraryBackup.exportM3U(tracks: library.tracks).write(to: url, atomically: true, encoding: .utf8) } catch {
            showErrorToast("Export failed", error.localizedDescription)
        }
    }
}

extension AppCoordinator {
    static func resolvedPlaylistURL(_ url: URL, source: TrackSource, isInfiniteMix: Bool) -> URL {
        if isInfiniteMix, source == .youtube, let vid = DropParser.youtubeVideoID(from: url),
           let single = URL(string: "https://www.youtube.com/watch?v=\(vid)") {
            return single
        }
        return url
    }

    struct IngestBatchResult {
        let total: Int
        let folder: String
        var added: [TrackRecord] = []
        var duplicate: TrackRecord?
        var skipped = 0
        var routedCount = 0
        var routedPluginName: String?
        var firstErrorReason: String?
    }

    func finalizeIngest(_ result: IngestBatchResult) {
        let isIdle = playback.currentTrack == nil || playback.status == .stopped
        if let first = result.added.first, isIdle { playback.play(first) }
        if result.total == 1, let single = result.added.first {
            notchController.showToast(title: isIdle ? "Playing in \(result.folder)" : "Added to \(result.folder)", subtitle: single.title, track: single, kind: .success, showPlayAction: !isIdle)
        } else if result.total == 1, let duplicate = result.duplicate {
            if isIdle { playback.play(duplicate) }
            notchController.showToast(title: "Already in Library", subtitle: duplicate.title, track: duplicate, kind: .duplicate, showPlayAction: !isIdle)
        } else if result.added.isEmpty, result.duplicate != nil, result.firstErrorReason == nil, result.routedCount == 0 {
            notchController.showToast(title: "Already in Library", subtitle: "\(result.skipped) tracks already stashed", track: result.duplicate, kind: .duplicate, showPlayAction: false)
        } else if result.added.isEmpty, let pluginName = result.routedPluginName, result.routedCount > 0 {
            let sub = result.routedCount == 1 ? "Routed via Smart Drop Router" : "\(result.routedCount) items routed via Smart Drop Router"
            notchController.showToast(title: "Stashed in \(pluginName)", subtitle: sub, kind: .success, showPlayAction: false)
        } else if result.added.isEmpty {
            notchController.showToast(title: "Can't stash this item", subtitle: result.firstErrorReason ?? "Only YouTube, Spotify, SoundCloud or audio files", kind: .error, showPlayAction: false)
        } else {
            let sub = result.routedCount > 0 ? "\(result.routedCount) stashed in \(result.routedPluginName ?? "plugin")" : (result.skipped > 0 ? "\(result.skipped) skipped" : "Saved to \(result.folder)")
            notchController.showToast(title: "Added \(result.added.count) tracks to \(result.folder)", subtitle: sub, kind: .batch(count: result.added.count), showPlayAction: false)
        }
    }

    /// Opens Settings; `category` (e.g. from the menu bar header) picks the pane, new window or not.
    func openSettings(category: SettingsCategory? = nil) {
        spotlightController.close()
        SettingsAndLicenseView.requestedCategory = category
        if settingsWindow == nil {
            let win = SettingsAndLicenseView.makeWindow(
                SettingsAndLicenseView(licenseManager: licenseManager, pluginRuntime: pluginRuntime, updateManager: updateManager)
            )
            if !win.setFrameUsingName("NotchThingSettings") { win.center() }
            win.setFrameAutosaveName("NotchThingSettings")
            settingsWindow = win
        }
        if settingsWindow?.isMiniaturized == true { settingsWindow?.deminiaturize(nil) }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
        if category != nil { NotificationCenter.default.post(name: SettingsAndLicenseView.selectCategoryNote, object: nil) }
    }
}
