import AppKit
import ApplicationServices
import Foundation

public struct ParsedShortcut: Equatable, Sendable {
    public let key: String
    public let command: Bool
    public let option: Bool
    public let control: Bool
    public let shift: Bool

    public static func parse(_ raw: String) -> ParsedShortcut? {
        let tokens = raw
            .lowercased()
            .split(separator: "+")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard let key = tokens.last, key.count == 1 else { return nil }
        let mods = Set(tokens.dropLast())
        let command = mods.contains("cmd") || mods.contains("command") || mods.contains("⌘")
        let option = mods.contains("opt") || mods.contains("option") || mods.contains("alt") || mods.contains("⌥")
        let control = mods.contains("ctrl") || mods.contains("control") || mods.contains("⌃")
        let shift = mods.contains("shift") || mods.contains("⇧")
        guard command || option || control else { return nil }
        return ParsedShortcut(key: key, command: command, option: option, control: control, shift: shift)
    }

    public func matches(keyChar: String, flags: NSEvent.ModifierFlags) -> Bool {
        guard keyChar.lowercased() == key else { return false }
        let relevant = flags.intersection([.command, .option, .control, .shift])
        return relevant.contains(.command) == command
            && relevant.contains(.option) == option
            && relevant.contains(.control) == control
            && relevant.contains(.shift) == shift
    }
}

/// Dispatches global & local keyboard shortcuts declared in `manifest.commands[]`.
public final class GlobalShortcutManager {
    nonisolated(unsafe) private var globalMonitor: Any?
    nonisolated(unsafe) private var localMonitor: Any?
    private let systemHotKeys = SystemHotKeys()
    private let manifestsProvider: () -> [PluginManifest]
    private let onTrigger: (String, String) -> Void

    public init(
        manifestsProvider: @escaping () -> [PluginManifest],
        onTrigger: @escaping (String, String) -> Void
    ) {
        self.manifestsProvider = manifestsProvider
        self.onTrigger = onTrigger
    }

    /// Whether NotchThing may type ⌘V for the person and, outside the App Store edition, hear ⌥N in other apps.
    public static var isAccessibilityTrusted: Bool {
        Edition.isAppStore ? mayPaste : AXIsProcessTrusted()
    }

    static var mayPaste: Bool {
        Edition.isAppStore ? CGPreflightPostEventAccess() : AXIsProcessTrusted()
    }

    /// Shortcuts registered with macOS work without asking.
    static var shortcutsWork: Bool { Edition.isAppStore || AXIsProcessTrusted() }

    public static func requestAccessibilityPermission() {
        if Edition.isAppStore {
            CGRequestPostEventAccess()
            return
        }
        let key = "AXTrustedCheckOptionPrompt" as CFString
        let options = [key: kCFBooleanTrue as Any] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    public func start() {
        if Edition.isAppStore {
            systemHotKeys.set(systemShortcuts())
            return
        }
        guard globalMonitor == nil, localMonitor == nil else { return }
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let chars = event.charactersIgnoringModifiers ?? ""
            let flags = event.modifierFlags
            Task { @MainActor in
                _ = self?.handle(keyChar: chars, flags: flags)
            }
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let chars = event.charactersIgnoringModifiers ?? ""
            let flags = event.modifierFlags
            if self?.handle(keyChar: chars, flags: flags) == true {
                return nil
            }
            return event
        }
    }

    deinit {
        stop()
    }

    private func systemShortcuts() -> [(ParsedShortcut, () -> Void)] {
        let toggle = ParsedShortcut(key: "n", command: false, option: true, control: false, shift: false)
        let commands = manifestsProvider().flatMap { manifest in
            (manifest.commands ?? []).compactMap { command in
                command.defaultShortcut.flatMap(ParsedShortcut.parse).map { shortcut in
                    (shortcut, { [onTrigger] in onTrigger(manifest.id, command.id) })
                }
            }
        }
        return [(toggle, { NotificationCenter.default.post(name: Notification.Name("nt.toggleNotchHUD"), object: nil) })] + commands
    }

    nonisolated public func stop() {
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        globalMonitor = nil
        localMonitor = nil
    }

    @discardableResult
    public func handle(keyChar: String, flags: NSEvent.ModifierFlags) -> Bool {
        guard !keyChar.isEmpty else { return false }
        if let toggleNotch = ParsedShortcut.parse("option+n"),
           toggleNotch.matches(keyChar: keyChar, flags: flags) {
            NotificationCenter.default.post(name: Notification.Name("nt.toggleNotchHUD"), object: nil)
            return true
        }
        for manifest in manifestsProvider() {
            for cmd in manifest.commands ?? [] {
                guard let raw = cmd.defaultShortcut,
                      let parsed = ParsedShortcut.parse(raw),
                      parsed.matches(keyChar: keyChar, flags: flags) else {
                    continue
                }
                onTrigger(manifest.id, cmd.id)
                return true
            }
        }
        return false
    }

    public static func mappedPluginKey(for event: NSEvent) -> String? {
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
