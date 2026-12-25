import AppKit
import SwiftUI

extension AppCoordinator {
    func setupMenuBar() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = MenuBarGlyph.image()
        let menu = NSMenu()
        let header = NSMenuItem(title: "NotchThing", action: #selector(menuOpenUpdates), keyEquivalent: "")
        header.view = MenuBarHeaderView(updateManager: updateManager) { [weak self] in self?.openSettings(category: .updates) }
        menu.addItem(header)
        menu.addItem(.separator())
        let libraryItem = NSMenuItem(title: "Open Library", action: #selector(menuOpenSpotlight), keyEquivalent: "k")
        libraryItem.isHidden = !pluginRuntime.musicEnabled
        self.libraryMenuItem = libraryItem
        menu.addItem(libraryItem)
        let pasteItem = NSMenuItem(
            title: "Paste into Notch",
            action: #selector(menuPasteURL),
            keyEquivalent: "V"
        )
        pasteItem.isHidden = !pluginRuntime.hasDropTarget
        self.pasteMenuItem = pasteItem
        menu.addItem(pasteItem)
        let hoverItem = NSMenuItem(title: "Expand Notch on Hover", action: #selector(menuToggleHover), keyEquivalent: "")
        hoverItem.state = (UserDefaults.standard.object(forKey: "nmp.hoverToExpand") as? Bool ?? true) ? .on : .off
        self.hoverMenuItem = hoverItem
        menu.addItem(hoverItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Check for Updates…", action: #selector(menuCheckForUpdates), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Welcome Guide…", action: #selector(menuOpenOnboarding), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Settings…", action: #selector(menuOpenSettings), keyEquivalent: ","))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit NotchThing", action: #selector(menuQuit), keyEquivalent: "q"))
        menu.items.forEach { $0.target = self }
        menu.delegate = self
        item.menu = menu
        self.statusItem = item
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        libraryMenuItem?.isHidden = !pluginRuntime.musicEnabled
        pasteMenuItem?.isHidden = !pluginRuntime.hasDropTarget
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
    @objc private func menuOpenUpdates() { openSettings(category: .updates) }
    @objc private func menuQuit() { NSApplication.shared.terminate(nil) }

    func registerHotkeys() {
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let mods = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            let key = event.charactersIgnoringModifiers?.lowercased()
            if mods == .command, key == "q" { NSApp.terminate(nil); return nil }
            if mods == .command, key == "," { self?.openSettings(); return nil }
            if mods == .command, key == "w" { NSApp.keyWindow?.performClose(nil); return nil }
            if mods == .command, key == "k" { self?.toggleSpotlight(); return nil }
            if mods == .command, key == "z",
               NSApp.keyWindow is SpotlightPanel,
               (NSApp.keyWindow?.firstResponder as? NSTextView)?.string.isEmpty ?? true,
               self?.library.undoLastDelete() != nil {
                return nil
            }
            if mods.contains(.option), event.keyCode == 49 { self?.toggleSpotlight(); return nil }
            if mods == [.command, .shift], key == "v" { self?.pasteFromClipboard(); return nil }
            if let self, self.windowState.isExpanded,
               !(NSApp.keyWindow?.firstResponder is NSTextView),
               let mapped = GlobalShortcutManager.mappedPluginKey(for: event) {
                let layoutMode = NotchSettingsDefaults.string(
                    forKey: NotchSettingsKey.hudLayoutMode,
                    fallback: NotchSettingsDefaults.hudLayoutMode
                )
                let targetId = self.pluginRuntime.effectiveTabId(layoutMode: layoutMode)
                if !targetId.isEmpty, self.pluginRuntime.host.dispatchKey(pluginId: targetId, key: mapped) {
                    return nil
                }
            }
            return event
        }
        if Edition.isAppStore {
            systemHotKeys.set([
                (ParsedShortcut(key: " ", command: false, option: true, control: false, shift: false), { [weak self] in self?.toggleSpotlight() }),
                (ParsedShortcut(key: "k", command: true, option: false, control: false, shift: true), { [weak self] in self?.toggleSpotlight() })
            ])
            return
        }
        globalKeyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let isOptSpace = event.modifierFlags.contains(.option) && event.keyCode == 49
            let isCmdShiftK = event.modifierFlags.contains([.command, .shift]) && event.charactersIgnoringModifiers?.lowercased() == "k"
            if isOptSpace || isCmdShiftK { Task { @MainActor in self?.toggleSpotlight() } }
        }
    }

    func observeSleepAndStartExternalMirror() {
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
                if !self.isSystemSleeping { await self.refreshExternalMirror() }
            }
        }
    }

    /// Shows what Music or Spotify is playing while nothing of ours is.
    private func refreshExternalMirror() async {
        guard playback.status == .stopped || playback.isMirroring else { return }
        let isOn = pluginRuntime.musicEnabled && UserDefaults.standard.object(forKey: "nmp.mirrorExternal") as? Bool ?? true
        let players = isOn ? ExternalPlayer.allCases.filter(\.isRunning) : []
        guard !players.isEmpty else { playback.clearExternalMirror(); return }
        let kept = playback.isExternalPaused ? playback.externalPlayer : nil
        let asked = playback.externalCommandCount
        let found = await Task.detached(priority: .utility) { ExternalMediaBridge.poll(players, keepingPaused: kept) }.value
        // A button pressed while asking makes the answer out of date.
        guard !Task.isCancelled, asked == playback.externalCommandCount, pluginRuntime.musicEnabled else { return }
        playback.updateExternalMirror(
            title: found?.title, artist: found?.artist, isExternalPlaying: found != nil,
            player: found?.player ?? .music, isPaused: found?.isPaused ?? false
        )
    }

    func sendToExternalPlayer(_ command: ExternalPlayer.Command, _ player: ExternalPlayer) {
        Task { [weak self] in
            await Task.detached(priority: .userInitiated) { ExternalMediaBridge.send(command, to: player) }.value
            try? await Task.sleep(for: .milliseconds(400))
            await self?.refreshExternalMirror()
        }
    }
}
