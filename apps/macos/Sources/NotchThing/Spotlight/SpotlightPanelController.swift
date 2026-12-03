import AppKit
import SwiftUI

final class SpotlightPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

final class SpotlightPanelController {
    private var panel: SpotlightPanel?
    nonisolated(unsafe) private var globalClickMonitor: Any?
    nonisolated(unsafe) private var localClickMonitor: Any?

    func toggle<Content: View>(rootView: Content) {
        if let panel, panel.isVisible {
            close()
            return
        }
        show(rootView: rootView)
    }

    func show<Content: View>(rootView: Content) {
        if panel == nil {
            let p = SpotlightPanel(
                contentRect: NSRect(x: 0, y: 0, width: 560, height: 440),
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            p.isOpaque = false
            p.backgroundColor = .clear
            p.hasShadow = false
            p.level = .floating
            p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            panel = p
        }
        let hosting = NSHostingView(rootView: rootView)
        hosting.wantsLayer = true
        hosting.layer?.cornerRadius = MagnetiteRadius.overlay
        hosting.layer?.masksToBounds = true
        panel?.contentView = hosting
        if let screen = NSScreen.main ?? NSScreen.screens.first {
            let vf = screen.visibleFrame
            let size = panel?.frame.size ?? NSSize(width: 560, height: 440)
            let x = min(max(vf.midX - size.width / 2, vf.minX + 8), max(vf.minX + 8, vf.maxX - size.width - 8))
            let y = min(max(vf.midY - size.height / 2 + 40, vf.minY + 8), max(vf.minY + 8, vf.maxY - size.height - 8))
            panel?.setFrameOrigin(NSPoint(x: x, y: y))
        }
        NSApp.activate(ignoringOtherApps: true)
        panel?.makeKeyAndOrderFront(nil)
        installOutsideClickMonitorsIfNeeded()
    }

    func close() {
        panel?.orderOut(nil)
        panel?.contentView = nil
        removeClickMonitors()
    }

    nonisolated private func removeClickMonitors() {
        if let m = globalClickMonitor { NSEvent.removeMonitor(m); globalClickMonitor = nil }
        if let m = localClickMonitor { NSEvent.removeMonitor(m); localClickMonitor = nil }
    }

    deinit {
        removeClickMonitors()
    }

    private func installOutsideClickMonitorsIfNeeded() {
        if globalClickMonitor == nil {
            globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
                Task { @MainActor in self?.handleClickOutsideIfNeeded() }
            }
        }
        if localClickMonitor == nil {
            localClickMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
                Task { @MainActor in self?.handleClickOutsideIfNeeded() }
                return event
            }
        }
    }

    @MainActor
    private func handleClickOutsideIfNeeded() {
        guard let panel, panel.isVisible, NSApp.modalWindow == nil else { return }
        let shouldClose = UserDefaults.standard.object(forKey: "nmp.closeSpotlightOnOutsideClick") as? Bool ?? true
        guard shouldClose else { return }
        let loc = NSEvent.mouseLocation
        if panel.frame.contains(loc) { return }
        if (panel.childWindows ?? []).contains(where: { $0.isVisible && $0.frame.contains(loc) }) { return }
        close()
    }
}
