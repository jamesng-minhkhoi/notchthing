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

    private var statusItem: NSStatusItem?
    private var hoverMenuItem: NSMenuItem?
    private var settingsWindow: NSWindow?
    private let onboardingController = OnboardingWindowController()

    override init() {
        self.library = LibraryStore(isPro: true)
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
        pluginRuntime.host.onNotification = { [weak self] event in
            self?.notchController.showToast(title: event.title, subtitle: event.body, kind: .success, showPlayAction: false)
        }
        notchController.onExpand = { [weak self] in
            _ = self?.pluginRuntime.host.broadcastSystemEvent(name: "hud:open")
        }
        pluginRuntime.start()
        setupMenuBar()
        showNotchHUD()
        registerHotkeys()
        if onboardingController.shouldShowOnLaunch {
            openOnboarding()
        }
    }

    func openOnboarding() {
        onboardingController.show(
            pluginRuntime: pluginRuntime,
            onTrySample: { [weak self] url in
                guard let self else { return }
                Task { @MainActor in
                    await self.ingest(urls: [url], folder: LibraryStore.defaultFolder)
                }
            },
            onFinish: { [weak self] in
                guard let self else { return }
                withAnimation(MagnetiteMotion.expand) {
                    self.windowState.isExpanded = true
                }
            }
        )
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
            onHandleDroppedURLs: { [weak self] urls, folder in
                Task { await self?.ingest(urls: urls, folder: folder) }
            },
            onDropStarted: { [weak self] folder in
                self?.notchController.showToast(
                    title: "Fetching track info…",
                    subtitle: "Resolving drop · \(folder)",
                    kind: .resolving,
                    showPlayAction: false
                )
            },
            onDropFailed: { [weak self] reason in
                self?.notchController.showToast(
                    title: "Can't stash this item",
                    subtitle: reason,
                    kind: .error,
                    showPlayAction: false
                )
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
        guard let str = NSPasteboard.general.string(forType: .string) else {
            notchController.showToast(
                title: "Clipboard is empty",
                subtitle: "Copy a YouTube, Spotify, or SoundCloud link",
                kind: .error,
                showPlayAction: false
            )
            return
        }
        switch DropParser.parse(text: str) {
        case .track(_, let url), .playlist(_, let url, _):
            notchController.showToast(
                title: "Fetching track info…",
                subtitle: url.host ?? LibraryStore.defaultFolder,
                kind: .resolving,
                showPlayAction: false
            )
            Task { await ingest(urls: [url], folder: LibraryStore.defaultFolder) }
        case .unsupported(let reason):
            notchController.showToast(
                title: "Unsupported URL",
                subtitle: reason,
                kind: .error,
                showPlayAction: false
            )
        }
    }

    func ingest(urls: [URL], folder: String) async {
        TraceLog.write("Drop", "ingest count=\(urls.count) urls=\(urls.map(\.absoluteString))")
        if windowState.toastMessage == nil || windowState.toastKind != .resolving {
            let hostHint = urls.count == 1 ? (urls.first?.host ?? urls.first?.lastPathComponent ?? folder) : "\(urls.count) items"
            notchController.showToast(
                title: "Fetching track info…",
                subtitle: "\(hostHint) · \(folder)",
                kind: .resolving,
                showPlayAction: false
            )
        }
        var result = IngestBatchResult(total: urls.count, folder: folder)
        for url in urls {
            switch await ingestOne(url: url, folder: folder) {
            case .added(let track): result.added.append(track)
            case .duplicate(let existing): result.duplicate = existing; result.skipped += 1
            case .unsupported(let reason):
                result.skipped += 1
                if result.firstErrorReason == nil { result.firstErrorReason = reason }
            case .capReached:
                notchController.showToast(
                    title: "Free limit reached (35/35)",
                    subtitle: "Unlock Unlimited Pro in Settings",
                    kind: .error,
                    showPlayAction: false
                )
                return
            }
        }
        finalizeIngest(result)
    }

    private enum IngestOutcome {
        case added(TrackRecord)
        case duplicate(TrackRecord)
        case unsupported(String)
        case capReached
    }

    private func ingestOne(url: URL, folder: String) async -> IngestOutcome {
        let target: (TrackSource, URL)
        switch DropParser.parse(url: url) {
        case .track(let source, let cleanURL):
            target = (source, cleanURL)
        case .playlist(let source, let cleanURL, let isMix):
            target = (source, Self.resolvedPlaylistURL(cleanURL, source: source, isInfiniteMix: isMix))
        case .unsupported(let reason):
            if url.isFileURL, pluginRuntime.routeNonMusicFileDrop(url: url) {
                return .unsupported("__routed_to_plugin__")
            }
            return .unsupported(reason)
        }
        let (source, resolvedURL) = target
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
        let panel = NSOpenPanel(); panel.allowsMultipleSelection = true; panel.canChooseDirectories = true; panel.allowedContentTypes = [.audio]
        if panel.runModal() == .OK { Task { await ingest(urls: panel.urls, folder: LibraryStore.defaultFolder) } }
    }

    func exportJSON() {
        let panel = NSSavePanel(); panel.nameFieldStringValue = "notchthing-backup.json"
        if panel.runModal() == .OK, let url = panel.url, let data = try? LibraryBackup.exportJSON(from: library) { try? data.write(to: url) }
    }

    func exportM3U() {
        let panel = NSSavePanel(); panel.nameFieldStringValue = "notchthing-playlist.m3u"
        if panel.runModal() == .OK, let url = panel.url { try? LibraryBackup.exportM3U(tracks: library.tracks).write(to: url, atomically: true, encoding: .utf8) }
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
        var firstErrorReason: String?
    }

    func finalizeIngest(_ result: IngestBatchResult) {
        let isIdle = playback.currentTrack == nil || playback.status == .stopped
        if let first = result.added.last, isIdle { playback.play(first) }
        if result.total == 1, let single = result.added.first {
            notchController.showToast(
                title: isIdle ? "Playing in \(result.folder)" : "Added to \(result.folder)",
                subtitle: single.title,
                track: single,
                kind: .success,
                showPlayAction: !isIdle
            )
        } else if result.total == 1, let duplicate = result.duplicate {
            if isIdle { playback.play(duplicate) }
            notchController.showToast(
                title: "Already in Library",
                subtitle: duplicate.title,
                track: duplicate,
                kind: .duplicate,
                showPlayAction: !isIdle
            )
        } else if result.added.isEmpty, result.duplicate != nil, result.firstErrorReason == nil {
            notchController.showToast(
                title: "Already in Library",
                subtitle: "\(result.skipped) tracks already stashed",
                track: result.duplicate,
                kind: .duplicate,
                showPlayAction: false
            )
        } else if result.added.isEmpty, result.firstErrorReason == "__routed_to_plugin__" {
            notchController.showToast(
                title: "Stashed in File Shelf",
                subtitle: "Routed via Smart Drop Router",
                kind: .success,
                showPlayAction: false
            )
        } else if result.added.isEmpty {
            let reason = result.firstErrorReason ?? "Only YouTube, Spotify, SoundCloud or audio files"
            notchController.showToast(
                title: "Can't stash this item",
                subtitle: reason,
                kind: .error,
                showPlayAction: false
            )
        } else {
            let sub = result.skipped > 0 ? "\(result.skipped) skipped" : "Saved to \(result.folder)"
            notchController.showToast(
                title: "Added \(result.added.count) tracks to \(result.folder)",
                subtitle: sub,
                kind: .batch(count: result.added.count),
                showPlayAction: false
            )
        }
    }

    func openSettings() {
        spotlightController.close()
        if settingsWindow == nil {
            let view = SettingsAndLicenseView(
                library: library,
                licenseManager: licenseManager,
                pluginRuntime: pluginRuntime,
                updateManager: updateManager,
                onExportJSON: { [weak self] in self?.exportJSON() },
                onExportM3U: { [weak self] in self?.exportM3U() }
            )
            let win = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 760, height: 600),
                styleMask: [.titled, .closable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            win.title = "NotchThing Settings"
            win.titleVisibility = .hidden
            win.titlebarAppearsTransparent = true
            win.appearance = NSAppearance(named: .darkAqua)
            win.backgroundColor = NSColor(red: 13 / 255, green: 13 / 255, blue: 18 / 255, alpha: 1)
            win.isReleasedWhenClosed = false
            win.level = .floating
            let hosting = NSHostingView(rootView: view)
            hosting.safeAreaRegions = []
            win.contentView = hosting
            win.center()
            settingsWindow = win
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    private func setupMenuBar() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "waveform", accessibilityDescription: "NotchThing")
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Open Library (⌘K)", action: #selector(menuOpenSpotlight), keyEquivalent: "k"))
        menu.addItem(NSMenuItem(title: "Paste URL from Clipboard (⌘⇧V)", action: #selector(menuPasteURL), keyEquivalent: "V"))
        let hoverItem = NSMenuItem(title: "Expand Notch on Hover", action: #selector(menuToggleHover), keyEquivalent: "")
        hoverItem.state = (UserDefaults.standard.object(forKey: "nmp.hoverToExpand") as? Bool ?? true) ? .on : .off
        self.hoverMenuItem = hoverItem
        menu.addItem(hoverItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Check for Updates…", action: #selector(menuCheckForUpdates), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Welcome Guide…", action: #selector(menuOpenOnboarding), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Settings…", action: #selector(menuOpenSettings), keyEquivalent: ","))
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(menuQuit), keyEquivalent: "q"))
        menu.items.forEach { $0.target = self }
        menu.delegate = self
        item.menu = menu
        self.statusItem = item
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        hoverMenuItem?.state = (UserDefaults.standard.object(forKey: "nmp.hoverToExpand") as? Bool ?? true) ? .on : .off
    }

    @objc private func menuOpenSpotlight() { toggleSpotlight() }
    @objc private func menuPasteURL() { pasteFromClipboard() }
    @objc private func menuToggleHover() {
        let next = !(UserDefaults.standard.object(forKey: "nmp.hoverToExpand") as? Bool ?? true)
        UserDefaults.standard.set(next, forKey: "nmp.hoverToExpand")
        hoverMenuItem?.state = next ? .on : .off
    }
    @objc private func menuCheckForUpdates() { updateManager.checkForUpdates() }
    @objc private func menuOpenOnboarding() { openOnboarding() }
    @objc private func menuOpenSettings() { openSettings() }
    @objc private func menuQuit() { NSApplication.shared.terminate(nil) }

    private func registerHotkeys() {
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers?.lowercased() == "q" {
                NSApp.terminate(nil); return nil
            }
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
            if let self, self.windowState.isExpanded,
               !(NSApp.keyWindow?.firstResponder is NSTextView),
               let key = Self.mappedPluginKey(for: event),
               self.pluginRuntime.host.dispatchKey(pluginId: self.pluginRuntime.activeTabId, key: key) {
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

    private static func mappedPluginKey(for event: NSEvent) -> String? {
        switch event.keyCode {
        case 49: return "space"
        case 36: return "enter"
        case 123: return "arrowLeft"
        case 124: return "arrowRight"
        case 51 where event.modifierFlags.contains(.command): return "delete"
        default: return nil
        }
    }
}
