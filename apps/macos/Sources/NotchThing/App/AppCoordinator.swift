import AppKit
import SwiftUI
import UniformTypeIdentifiers

@Observable
final class AppCoordinator: NSObject, NSMenuDelegate {
    let library = LibraryStore()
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
    @ObservationIgnored let systemHotKeys = SystemHotKeys()
    @ObservationIgnored nonisolated(unsafe) var externalMirrorTask: Task<Void, Never>?
    @ObservationIgnored nonisolated(unsafe) var sleepObservers: [NSObjectProtocol] = []
    var isSystemSleeping = false

    override init() {
        self.notchController = NotchPanelController(windowState: windowState)
        super.init()
        self.playback.onDurationLearned = { [weak self] id, seconds in self?.library.updateDuration(for: id, seconds: seconds) }
        self.playback.onTrackEnded = { [weak self] in self?.handleTrackEnded() }
        self.playback.onRemoteSkip = { [weak self] forward in
            guard self?.pluginRuntime.musicEnabled == true else { return }
            self?.skip(forward: forward)
        }
        self.playback.onExternalCommand = { [weak self] command, player in self?.sendToExternalPlayer(command, player) }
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
        pluginRuntime.onRequestSettings = { [weak self] in self?.openSettings() }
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
        playback.onPlayerWindowShown = { [weak self] in self?.notchController.dockMiniPlayer() }
        notchController.onExpand = { [weak self] in _ = self?.pluginRuntime.host.broadcastSystemEvent(name: "hud:open") }
        pluginRuntime.start()
        setupMenuBar()
        showNotchHUD()
        registerHotkeys()
        observeSleepAndStartExternalMirror()
        if let notice = library.damageNotice { showErrorToast("Your library couldn't be read", notice) }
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
            onDropped: { [weak self] content, destination in Task { await self?.ingest(content, to: destination) } },
            onDropFailed: { [weak self] reason in self?.showErrorToast("Can't save this", reason) },
            onLocateTrack: { [weak self] track in self?.locateFile(for: track) },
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
            onLocateTrack: { [weak self] track in self?.locateFile(for: track) },
            onOpenSettings: { [weak self] in self?.openSettings() },
            onClose: { [weak self] in self?.spotlightController.close() },
            onImportBackup: { [weak self] in self?.importLibraryBackup() },
            onExportJSON: { [weak self] in self?.exportJSON() },
            onExportM3U: { [weak self] in self?.exportM3U() }
        )
        spotlightController.toggle(rootView: view)
    }

    func detachMiniPlayer() {
        if playback.revealPlayerWindow() { return }
        let mini = DetachedMiniPlayerView(
            playback: playback,
            onNext: { [weak self] in self?.skip(forward: true) },
            onDock: { [weak self] in self?.notchController.dockMiniPlayer() }
        )
        notchController.showDetachedMiniPlayer(rootView: mini)
    }

    func showErrorToast(_ title: String, _ subtitle: String) {
        notchController.showToast(title: title, subtitle: subtitle, kind: .error, showPlayAction: false)
    }

    private func handleTrackEnded() {
        switch playback.afterTrack {
        case .stop:
            playback.stop(); return
        case .repeatOne:
            if let current = playback.currentTrack { playback.play(current); return }
        case .next, .shuffle: break
        }
        if let queued = library.popNextQueuedTrack() { playback.play(queued); return }
        let list = library.tracks
        if playback.afterTrack != .shuffle, let current = playback.currentTrack,
           let idx = list.firstIndex(where: { $0.id == current.id }), idx >= list.count - 1 {
            playback.stop(); return
        }
        skip(forward: true)
    }

    /// Moves past a song that won't play. Once every song has failed it stays on the last one.
    private func handlePlaybackErrorAutoAdvance() {
        guard let next = library.nextTrack(after: playback.currentTrack, skipping: playback.failedTrackIDs) else {
            playback.failedTrackIDs.removeAll()
            return
        }
        library.removeFromQueue(next)
        playback.play(next)
    }

    func skip(forward: Bool) {
        if playback.isMirroring { playback.controlExternalPlayer(forward ? .next : .previous); return }
        if forward, let queued = library.popNextQueuedTrack() { playback.play(queued); return }
        let list = library.tracks
        guard !list.isEmpty else { return }
        if forward, playback.afterTrack == .shuffle, list.count > 1,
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
        if panel.runModal() == .OK { let picked = DroppedContent(urls: panel.urls); Task { await ingest(picked, to: .folder(LibraryStore.defaultFolder)) } }
    }

    func importLibraryBackup() {
        let panel = NSOpenPanel(); panel.allowsMultipleSelection = false; panel.canChooseDirectories = false; panel.allowedContentTypes = [.json]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let count = try LibraryBackup.importJSON(try Data(contentsOf: url), into: library)
            notchController.showToast(title: "Backup imported", subtitle: "\(count) song\(count == 1 ? "" : "s") added", kind: .success, showPlayAction: false)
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
    /// Opens Settings; `category` (e.g. from the menu bar header) picks the pane, new window or not.
    func openSettings(category: SettingsCategory? = nil) {
        spotlightController.close()
        SettingsAndLicenseView.requestedCategory = category
        if settingsWindow == nil {
            let win = SettingsAndLicenseView.makeWindow(
                SettingsAndLicenseView(pluginRuntime: pluginRuntime, updateManager: updateManager)
            )
            if !win.setFrameUsingName("NotchThingSettings") { win.center() }
            win.setFrameAutosaveName("NotchThingSettings")
            settingsWindow = win
        }
        if let win = settingsWindow, !win.isVisible, !win.isMiniaturized { SettingsAndLicenseView.resetIfFullHeight(win) }
        if settingsWindow?.isMiniaturized == true { settingsWindow?.deminiaturize(nil) }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
        if category != nil { NotificationCenter.default.post(name: SettingsAndLicenseView.selectCategoryNote, object: nil) }
    }
}
