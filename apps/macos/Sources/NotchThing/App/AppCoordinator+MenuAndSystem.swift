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
            title: pluginRuntime.musicEnabled ? "Paste URL from Clipboard" : "Paste into Notch",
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
        pasteMenuItem?.title = pluginRuntime.musicEnabled ? "Paste URL from Clipboard" : "Paste into Notch"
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
               !(NSApp.keyWindow?.firstResponder is NSTextView) {
                self?.library.undoLastDelete()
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
                guard !self.isSystemSleeping else { continue }
                guard self.pluginRuntime.musicEnabled else {
                    if self.playback.status == .mirroringExternal || self.playback.externalMirrorTitle != nil {
                        self.playback.updateExternalMirror(title: nil, artist: nil, isExternalPlaying: false)
                    }
                    continue
                }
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
