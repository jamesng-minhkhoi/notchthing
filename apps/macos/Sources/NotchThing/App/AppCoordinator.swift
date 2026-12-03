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
    @ObservationIgnored nonisolated(unsafe) private var localKeyMonitor: Any?
    @ObservationIgnored nonisolated(unsafe) private var globalKeyMonitor: Any?
    @ObservationIgnored nonisolated(unsafe) private var externalMirrorTask: Task<Void, Never>?
    @ObservationIgnored nonisolated(unsafe) private var sleepObservers: [NSObjectProtocol] = []
    private var isSystemSleeping = false

    override init() {
        self.library = LibraryStore(isPro: true)
        self.notchController = NotchPanelController(windowState: windowState)
        super.init()
        self.playback.onDurationLearned = { [weak self] id, seconds in self?.library.updateDuration(for: id, seconds: seconds) }
        self.playback.onTrackEnded = { [weak self] in self?.handleTrackEnded() }
        self.playback.onRemoteSkip = { [weak self] forward in self?.skip(forward: forward) }
        self.playback.onPlaybackError = { [weak self] in self?.handlePlaybackErrorAutoAdvance() }
        self.updateManager.isPlaybackActive = { [weak playback] in playback?.isPlaying ?? false }
        if let first = library.tracks.first { playback.prime(first) }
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
        pluginRuntime.host.onNotification = { [weak self] event in
            self?.notchController.showToast(title: event.title, subtitle: event.body, kind: .success, showPlayAction: false)
        }
        pluginRuntime.onRequestExpandHUD = { [weak self] in
            guard let self else { return }
            withAnimation(MagnetiteMotion.expand) { self.windowState.isExpanded = true }
            self.notchController.panel?.makeKeyAndOrderFront(nil)
        }
        notchController.onExpand = { [weak self] in _ = self?.pluginRuntime.host.broadcastSystemEvent(name: "hud:open") }
        pluginRuntime.start()
        setupMenuBar()
        showNotchHUD()
        registerHotkeys()
        observeSleepAndStartExternalMirror()
        if onboardingController.shouldShowOnLaunch { openOnboarding() }
    }

    func openOnboarding() {
        onboardingController.show(
            pluginRuntime: pluginRuntime,
            onTrySample: { [weak self] url in
                Task { @MainActor [weak self] in await self?.ingest(urls: [url], folder: LibraryStore.defaultFolder) }
            },
            onFinish: { [weak self] in
                withAnimation(MagnetiteMotion.expand) { self?.windowState.isExpanded = true }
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
            showErrorToast("Clipboard is empty", "Copy a YouTube, Spotify, or SoundCloud link")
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

    func openSettings() {
        spotlightController.close()
        if settingsWindow == nil {
            let view = SettingsAndLicenseView(licenseManager: licenseManager, pluginRuntime: pluginRuntime, updateManager: updateManager)
            let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 790, height: 620), styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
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
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let mods = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            let key = event.charactersIgnoringModifiers?.lowercased()
            if mods == .command, key == "q" { NSApp.terminate(nil); return nil }
            if mods == .command, key == "," { self?.openSettings(); return nil }
            if mods == .command, key == "w" { NSApp.keyWindow?.performClose(nil); return nil }
            if mods == .command, key == "k" { self?.toggleSpotlight(); return nil }
            if mods == .command, key == "z",
               NSApp.keyWindow is SpotlightPanel,
               !(NSApp.keyWindow?.firstResponder is NSTextView) {
                self?.library.undoLastDelete()
                return nil
            }
            if mods.contains(.option), event.keyCode == 49 { self?.toggleSpotlight(); return nil }
            if mods == [.command, .shift], key == "v" { self?.pasteFromClipboard(); return nil }
            if let self, self.windowState.isExpanded,
               !(NSApp.keyWindow?.firstResponder is NSTextView),
               let mapped = GlobalShortcutManager.mappedPluginKey(for: event),
               self.pluginRuntime.host.dispatchKey(pluginId: self.pluginRuntime.activeTabId, key: mapped) {
                return nil
            }
            return event
        }
        globalKeyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let isOptSpace = event.modifierFlags.contains(.option) && event.keyCode == 49
            let isCmdShiftK = event.modifierFlags.contains([.command, .shift]) && event.charactersIgnoringModifiers?.lowercased() == "k"
            if isOptSpace || isCmdShiftK { Task { @MainActor in self?.toggleSpotlight() } }
        }
    }

    private func observeSleepAndStartExternalMirror() {
        let nc = NSWorkspace.shared.notificationCenter
        sleepObservers.append(nc.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.isSystemSleeping = true }
        })
        sleepObservers.append(nc.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.isSystemSleeping = false }
        })
        externalMirrorTask?.cancel()
        externalMirrorTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(5))
                guard !Task.isCancelled, let self else { break }
                guard !self.isSystemSleeping else { continue }
                let enabled = UserDefaults.standard.object(forKey: "nmp.mirrorExternal") as? Bool ?? true
                guard self.playback.status == .stopped || self.playback.status == .mirroringExternal else { continue }
                let running = Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
                let checkMusic = enabled && running.contains("com.apple.Music")
                let checkSpotify = enabled && running.contains("com.spotify.client")
                guard checkMusic || checkSpotify else {
                    if self.playback.status == .mirroringExternal {
                        self.playback.updateExternalMirror(title: nil, artist: nil, isExternalPlaying: false)
                    }
                    continue
                }
                let match = await Task.detached(priority: .utility) {
                    ExternalMediaBridge.poll(checkMusic: checkMusic, checkSpotify: checkSpotify)
                }.value
                guard !Task.isCancelled else { break }
                self.playback.updateExternalMirror(title: match?.title, artist: match?.artist, isExternalPlaying: match != nil)
            }
        }
    }
}
