import AppKit
import Carbon.HIToolbox

/// Shortcuts registered with macOS itself. Unlike watching the keyboard they need no permission, so the App Store
/// edition uses them. macOS hands us the key, so nothing else receives it.
final class SystemHotKeys {
    private struct Binding {
        let shortcut: ParsedShortcut
        let action: () -> Void
    }

    private nonisolated static let signature = OSType(0x4E54_4853) // "NTHS"
    private static var nextID: UInt32 = 1
    private static var active: [UInt32: () -> Void] = [:]
    private static var handler: EventHandlerRef?

    nonisolated(unsafe) private var refs: [(id: UInt32, ref: EventHotKeyRef)] = []
    nonisolated(unsafe) private var monitor: Any?
    nonisolated(unsafe) private var layoutObserver: NSObjectProtocol?
    private var bindings: [Binding] = []

    /// Replaces everything registered before.
    func set(_ shortcuts: [(ParsedShortcut, () -> Void)]) {
        bindings = shortcuts.map { Binding(shortcut: $0.0, action: $0.1) }
        register()
        guard layoutObserver == nil else { return }
        // The same letter sits on another key in another keyboard layout.
        layoutObserver = DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String), object: nil, queue: .main
        ) { [weak self] _ in MainActor.assumeIsolated { self?.register() } }
    }

    func clear() {
        bindings = []
        register()
    }

    deinit {
        for item in refs { UnregisterEventHotKey(item.ref) }
        if let monitor { NSEvent.removeMonitor(monitor) }
        if let layoutObserver { DistributedNotificationCenter.default().removeObserver(layoutObserver) }
    }

    private func register() {
        for item in refs {
            UnregisterEventHotKey(item.ref)
            Self.active[item.id] = nil
        }
        refs = []
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        Self.installHandler()

        var refused: [Binding] = []
        for binding in bindings {
            guard let keyCode = Self.keyCode(for: binding.shortcut.key) else { refused.append(binding); continue }
            let id = Self.nextID
            Self.nextID += 1
            var ref: EventHotKeyRef?
            let status = RegisterEventHotKey(
                keyCode, binding.shortcut.carbonModifiers, EventHotKeyID(signature: Self.signature, id: id),
                GetApplicationEventTarget(), 0, &ref
            )
            guard status == noErr, let ref else { refused.append(binding); continue }
            refs.append((id, ref))
            Self.active[id] = binding.action
        }
        // Early macOS 15 refuses ⌥-only shortcuts to sandboxed apps; watching the keyboard still works there once allowed.
        guard !refused.isEmpty else { return }
        monitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { event in
            let key = event.charactersIgnoringModifiers ?? ""
            let flags = event.modifierFlags
            MainActor.assumeIsolated { refused.first { $0.shortcut.matches(keyChar: key, flags: flags) }?.action() }
        }
    }

    private static func installHandler() {
        guard handler == nil else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var hotKey = EventHotKeyID()
            GetEventParameter(
                event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                MemoryLayout<EventHotKeyID>.size, nil, &hotKey
            )
            guard hotKey.signature == SystemHotKeys.signature else { return OSStatus(eventNotHandledErr) }
            let id = hotKey.id
            return MainActor.assumeIsolated {
                guard let action = SystemHotKeys.active[id] else { return OSStatus(eventNotHandledErr) }
                action()
                return noErr
            }
        }, 1, &spec, nil, &handler)
    }

    /// The key that types `character` in the current keyboard layout.
    static func keyCode(for character: String) -> UInt32? {
        if character == " " { return UInt32(kVK_Space) }
        guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let pointer = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(pointer).takeUnretainedValue() as Data
        return data.withUnsafeBytes { raw -> UInt32? in
            guard let layout = raw.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return nil }
            return (UInt16(0)..<128).first { code in
                var dead: UInt32 = 0
                var length = 0
                var text = [UniChar](repeating: 0, count: 4)
                let status = UCKeyTranslate(
                    layout, code, UInt16(kUCKeyActionDown), 0, UInt32(LMGetKbdType()),
                    OptionBits(kUCKeyTranslateNoDeadKeysMask), &dead, text.count, &length, &text
                )
                return status == noErr && String(utf16CodeUnits: text, count: length).lowercased() == character
            }.map(UInt32.init)
        }
    }
}

private extension ParsedShortcut {
    var carbonModifiers: UInt32 {
        UInt32((command ? cmdKey : 0) | (option ? optionKey : 0) | (control ? controlKey : 0) | (shift ? shiftKey : 0))
    }
}
