import AppKit
import SwiftUI
import UniformTypeIdentifiers

@Observable
final class AppCoordinator: NSObject, NSMenuDelegate {
    let licenseManager = LicenseManager()
    let library: LibraryStore
    let playback = PlaybackEngine()
    let windowState = NotchWindowState()
    let notchController: NotchPanelController
    let spotlightController = SpotlightPanelController()

    private var statusItem: NSStatusItem?
    private var hoverMenuItem: NSMenuItem?
    private var settingsWindow: NSWindow?

    override init() {
        self.library = LibraryStore(isPro: licenseManager.isProUnlocked)
        self.notchController = NotchPanelController(windowState: windowState)
        super.init()
        self.playback.onDurationLearned = { [weak self] id, seconds in
            self?.library.updateDuration(for: id, seconds: seconds)
        }
        self.playback.onTrackEnded = { [weak self] in
            self?.handleTrackEnded()
        }
        if let first = library.tracks.first {
            playback.prime(first)
        }
    }

    func start() {
        NSApp.setActivationPolicy(.accessory)
        setupMenuBar()
        showNotchHUD()
        registerHotkeys()
    }

    func showNotchHUD() {
        let hud = NotchHUDView(
            windowState: windowState,
            playback: playback,
            library: library,
            onOpenSpotlight: { [weak self] in self?.toggleSpotlight() },
            onOpenSettings: { [weak self] in self?.openSettings() },
            onDetachMiniPlayer: { [weak self] in self?.detachMiniPlayer() },
            onHandleDroppedURLs: { [weak self] urls, folder in
                Task { await self?.ingest(urls: urls, folder: folder) }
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
        let view = SpotlightLibraryView(
            library: library,
            playback: playback,
            onImportFiles: { [weak self] in self?.importLocalFiles() },
            onUnlockPro: { [weak self] in self?.openSettings() },
            onClose: { [weak self] in self?.spotlightController.close() }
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

    func pasteFromClipboard() {
        guard let str = NSPasteboard.general.string(forType: .string) else { return }
        switch DropParser.parse(text: str) {
        case .track(_, let url), .playlist(_, let url, _):
            Task { await ingest(urls: [url], folder: LibraryStore.defaultFolder) }
        case .unsupported:
            notchController.showToast(title: "Unsupported URL", subtitle: "Copy a YouTube, Spotify, or SoundCloud link")
        }
    }

    func ingest(urls: [URL], folder: String) async {
        TraceLog.write("Drop", "ingest count=\(urls.count) urls=\(urls.map(\.absoluteString))")
        var result = IngestBatchResult(total: urls.count, folder: folder)
        for url in urls {
            switch await ingestOne(url: url, folder: folder) {
            case .added(let track): result.added.append(track)
            case .duplicate(let existing): result.duplicate = existing; result.skipped += 1
            case .skipped: result.skipped += 1
            case .capReached:
                notchController.showToast(title: "Free limit reached (35/35)", subtitle: "Unlock Unlimited Pro")
                return
            }
        }
        finalizeIngest(result)
    }

    private enum IngestOutcome {
        case added(TrackRecord)
        case duplicate(TrackRecord)
        case skipped
        case capReached
    }

    private func ingestOne(url: URL, folder: String) async -> IngestOutcome {
        let target: (TrackSource, URL)? = switch DropParser.parse(url: url) {
        case .track(let source, let cleanURL): (source, cleanURL)
        case .playlist(let source, let cleanURL, let isMix):
            (source, Self.resolvedPlaylistURL(cleanURL, source: source, isInfiniteMix: isMix))
        case .unsupported: nil
        }
        guard let (source, resolvedURL) = target else { return .skipped }
        let meta = await MetadataResolver.resolve(url: resolvedURL, source: source)
        let bookmark = source == .local ? BookmarkStore.createBookmark(for: resolvedURL) : nil
        let res = library.addTrack(
            title: meta.title, artist: meta.artist, source: source, url: resolvedURL,
            durationSeconds: meta.durationSeconds, artworkURLString: meta.artworkURLString,
            bookmarkData: bookmark, folderName: folder
        )
        switch res {
        case .added(let track): return .added(track)
        case .duplicate(let existing): return .duplicate(existing)
        case .freeCapReached: return .capReached
        }
    }

    private func handleTrackEnded() {
        if playback.stopAfterCurrentTrack {
            playback.stop()
            return
        }
        if playback.loopEnabled, let current = playback.currentTrack {
            playback.play(current)
            return
        }
        if let queued = library.popNextQueuedTrack() {
            playback.play(queued)
            return
        }
        let list = library.tracks
        if let current = playback.currentTrack,
           let idx = list.firstIndex(where: { $0.id == current.id }),
           idx >= list.count - 1 {
            playback.stop()
            return
        }
        skip(forward: true)
    }

    func skip(forward: Bool) {
        let list = library.tracks
        guard !list.isEmpty else { return }
        if let current = playback.currentTrack, let idx = list.firstIndex(where: { $0.id == current.id }) {
            let nextIdx = forward ? (idx + 1) % list.count : (idx - 1 + list.count) % list.count
            playback.play(list[nextIdx])
        } else if let first = list.first {
            playback.play(first)
        }
    }

    func importLocalFiles() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = true
        panel.allowedContentTypes = [.audio]
        if panel.runModal() == .OK {
            Task { await ingest(urls: panel.urls, folder: LibraryStore.defaultFolder) }
        }
    }

    func exportJSON() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "notch-music-backup.json"
        if panel.runModal() == .OK, let url = panel.url, let data = try? LibraryBackup.exportJSON(from: library) {
            try? data.write(to: url)
        }
    }

    func exportM3U() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "notch-music-playlist.m3u"
        if panel.runModal() == .OK, let url = panel.url {
            let m3u = LibraryBackup.exportM3U(tracks: library.tracks)
            try? m3u.write(to: url, atomically: true, encoding: .utf8)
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
    }

    func finalizeIngest(_ result: IngestBatchResult) {
        let isIdle = playback.currentTrack == nil || playback.status == .stopped
        if let first = result.added.last, isIdle { playback.play(first) }
        if result.total == 1, let single = result.added.first {
            notchController.showToast(title: "Added to \(result.folder)", subtitle: single.title, track: isIdle ? nil : single)
        } else if result.total == 1, let duplicate = result.duplicate {
            if isIdle { playback.play(duplicate) }
            notchController.showToast(title: "Already in Library", subtitle: duplicate.title, track: isIdle ? nil : duplicate)
        } else if !result.added.isEmpty || result.skipped > 0 {
            let sub = result.skipped > 0 ? "Skipped \(result.skipped)" : nil
            notchController.showToast(title: "Added \(result.added.count) tracks", subtitle: sub)
        }
    }

    func openSettings() {
        spotlightController.close()
        if settingsWindow == nil {
            let view = SettingsAndLicenseView(
                library: library,
                licenseManager: licenseManager,
                onExportJSON: { [weak self] in self?.exportJSON() },
                onExportM3U: { [weak self] in self?.exportM3U() }
            )
            let win = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 480, height: 340),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            win.title = "NotchPlayer Settings"
            win.isReleasedWhenClosed = false
            win.level = .floating
            win.contentView = NSHostingView(rootView: view)
            win.center()
            settingsWindow = win
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    private func setupMenuBar() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "waveform", accessibilityDescription: "Notch Music Player")
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Open Library (⌘K)", action: #selector(menuOpenSpotlight), keyEquivalent: "k"))
        menu.addItem(NSMenuItem(title: "Paste URL from Clipboard (⌘⇧V)", action: #selector(menuPasteURL), keyEquivalent: "V"))
        let hoverItem = NSMenuItem(title: "Expand Notch on Hover", action: #selector(menuToggleHover), keyEquivalent: "")
        hoverItem.state = (UserDefaults.standard.object(forKey: "nmp.hoverToExpand") as? Bool ?? true) ? .on : .off
        self.hoverMenuItem = hoverItem
        menu.addItem(hoverItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Settings…", action: #selector(menuOpenSettings), keyEquivalent: ","))
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        menu.items.forEach { $0.target = self }
        menu.delegate = self
        item.menu = menu
        self.statusItem = item
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        let hoverEnabled = UserDefaults.standard.object(forKey: "nmp.hoverToExpand") as? Bool ?? true
        hoverMenuItem?.state = hoverEnabled ? .on : .off
    }

    @objc private func menuOpenSpotlight() { toggleSpotlight() }
    @objc private func menuPasteURL() { pasteFromClipboard() }
    @objc private func menuToggleHover() {
        let current = UserDefaults.standard.object(forKey: "nmp.hoverToExpand") as? Bool ?? true
        let next = !current
        UserDefaults.standard.set(next, forKey: "nmp.hoverToExpand")
        hoverMenuItem?.state = next ? .on : .off
    }
    @objc private func menuOpenSettings() { openSettings() }

    private func registerHotkeys() {
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers == "," {
                self?.openSettings()
                return nil
            }
            if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers?.lowercased() == "k" {
                self?.toggleSpotlight()
                return nil
            }
            if event.modifierFlags.contains(.option), event.keyCode == 49 {
                self?.toggleSpotlight()
                return nil
            }
            if event.modifierFlags.contains([.command, .shift]), event.charactersIgnoringModifiers?.lowercased() == "v" {
                self?.pasteFromClipboard()
                return nil
            }
            return event
        }
        NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let isOptSpace = event.modifierFlags.contains(.option) && event.keyCode == 49
            let isCmdShiftK = event.modifierFlags.contains([.command, .shift])
                && event.charactersIgnoringModifiers?.lowercased() == "k"
            if isOptSpace || isCmdShiftK {
                Task { @MainActor in self?.toggleSpotlight() }
            }
        }
    }
}
