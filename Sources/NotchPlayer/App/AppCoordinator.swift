import AppKit
import SwiftUI
import UniformTypeIdentifiers

@Observable
final class AppCoordinator {
    let licenseManager = LicenseManager()
    let library: LibraryStore
    let playback = PlaybackEngine()
    let windowState = NotchWindowState()
    let notchController: NotchPanelController
    let spotlightController = SpotlightPanelController()

    private var statusItem: NSStatusItem?

    init() {
        self.library = LibraryStore(isPro: licenseManager.isProUnlocked)
        self.notchController = NotchPanelController(windowState: windowState)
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
            onDetachMiniPlayer: { [weak self] in self?.detachMiniPlayer() },
            onHandleDroppedURLs: { [weak self] urls, folder in
                Task { await self?.ingest(urls: urls, folder: folder) }
            },
            onSwipeSkip: { [weak self] next in self?.skip(forward: next) },
            onHoverChanged: { [weak self] hov in self?.notchController.handleHoverChanged(hov) },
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
        if case .track(let source, let url) = DropParser.parse(text: str) {
            Task { await ingestSingle(url: url, source: source, folder: LibraryStore.defaultFolder) }
        } else {
            notchController.showToast(title: "Unsupported URL", subtitle: "Copy a YouTube, Spotify, or SoundCloud link")
        }
    }

    func ingest(urls: [URL], folder: String) async {
        var addedCount = 0
        var skippedCount = 0
        var lastTitle = ""
        for url in urls {
            let outcome = await ingestOne(url: url, folder: folder)
            switch outcome {
            case .added(let title):
                addedCount += 1
                lastTitle = title
            case .skipped:
                skippedCount += 1
            case .capReached:
                notchController.showToast(title: "Free limit reached (35/35)", subtitle: "Unlock Unlimited Pro")
                return
            }
        }
        if urls.count == 1, addedCount == 1 {
            notchController.showToast(title: "Added to \(folder)", subtitle: lastTitle)
        } else if addedCount > 0 || skippedCount > 0 {
            let sub = skippedCount > 0 ? "Skipped \(skippedCount)" : nil
            notchController.showToast(title: "Added \(addedCount) tracks", subtitle: sub)
        }
    }

    private enum IngestOutcome {
        case added(String)
        case skipped
        case capReached
    }

    private func ingestOne(url: URL, folder: String) async -> IngestOutcome {
        switch DropParser.parse(url: url) {
        case .track(let source, let cleanURL):
            let meta = await MetadataResolver.resolve(url: cleanURL, source: source)
            let bookmark = source == .local ? BookmarkStore.createBookmark(for: cleanURL) : nil
            let res = library.addTrack(
                title: meta.title,
                artist: meta.artist,
                source: source,
                url: cleanURL,
                durationSeconds: meta.durationSeconds,
                artworkURLString: meta.artworkURLString,
                bookmarkData: bookmark,
                folderName: folder
            )
            switch res {
            case .added(let track): return .added(track.title)
            case .duplicate: return .skipped
            case .freeCapReached: return .capReached
            }
        case .playlist(let source, let cleanURL, let isInfiniteMix):
            let resolvedURL: URL = {
                if isInfiniteMix, source == .youtube, let vid = DropParser.youtubeVideoID(from: cleanURL),
                   let single = URL(string: "https://www.youtube.com/watch?v=\(vid)") {
                    return single
                }
                return cleanURL
            }()
            let meta = await MetadataResolver.resolve(url: resolvedURL, source: source)
            let res = library.addTrack(
                title: meta.title, artist: meta.artist, source: source,
                url: resolvedURL, artworkURLString: meta.artworkURLString, folderName: folder
            )
            return res == .freeCapReached ? .capReached : .added(meta.title)
        case .unsupported:
            return .skipped
        }
    }

    private func ingestSingle(url: URL, source: TrackSource, folder: String) async {
        await ingest(urls: [url], folder: folder)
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

    private func openSettings() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
    }

    private func setupMenuBar() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "waveform", accessibilityDescription: "Notch Music Player")
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Open Library (⌘K)", action: #selector(menuOpenSpotlight), keyEquivalent: "k"))
        menu.addItem(NSMenuItem(title: "Paste URL from Clipboard (⌘⇧V)", action: #selector(menuPasteURL), keyEquivalent: "V"))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Settings…", action: #selector(menuOpenSettings), keyEquivalent: ","))
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        menu.items.forEach { $0.target = self }
        item.menu = menu
        self.statusItem = item
    }

    @objc private func menuOpenSpotlight() { toggleSpotlight() }
    @objc private func menuPasteURL() { pasteFromClipboard() }
    @objc private func menuOpenSettings() { openSettings() }

    private func registerHotkeys() {
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers?.lowercased() == "k" {
                self?.toggleSpotlight()
                return nil
            }
            if event.modifierFlags.contains([.command, .shift]), event.charactersIgnoringModifiers?.lowercased() == "v" {
                self?.pasteFromClipboard()
                return nil
            }
            return event
        }
    }
}
