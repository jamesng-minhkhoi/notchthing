import AppKit
import SwiftUI

final class NotchPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@Observable
final class NotchWindowState {
    var isExpanded: Bool = false
    var isDraggingOver: Bool = false
    var showFolderHold: Bool = false
    var toastMessage: String?
    var toastSubtitle: String?
    var isMiniPlayerDetached: Bool = false
    var hasHardwareNotch: Bool = false
}

final class NotchPanelController: NSObject {
    private var panel: NotchPanel?
    private var miniPanel: NotchPanel?
    private let windowState: NotchWindowState
    private var hoverTimer: Task<Void, Never>?
    private var collapseTimer: Task<Void, Never>?
    private var folderHoldTimer: Task<Void, Never>?

    init(windowState: NotchWindowState) {
        self.windowState = windowState
        super.init()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(repositionPanels),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    func showNotchPanel<Content: View>(rootView: Content) {
        if panel == nil {
            let p = NotchPanel(
                contentRect: NSRect(x: 0, y: 0, width: 410, height: 240),
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            p.isOpaque = false
            p.backgroundColor = .clear
            p.hasShadow = false
            p.level = .statusBar + 1
            p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            panel = p
        }
        let hosting = NSHostingView(rootView: rootView)
        hosting.wantsLayer = true
        hosting.layer?.backgroundColor = NSColor.clear.cgColor
        panel?.contentView = hosting
        repositionPanels()
        panel?.orderFrontRegardless()
    }

    func handleHoverChanged(_ hovering: Bool) {
        hoverTimer?.cancel()
        collapseTimer?.cancel()
        if hovering {
            hoverTimer = Task {
                try? await Task.sleep(for: .milliseconds(200))
                guard !Task.isCancelled else { return }
                withAnimation(MagnetiteMotion.expand) {
                    windowState.isExpanded = true
                }
            }
        } else if !windowState.isDraggingOver {
            collapseTimer = Task {
                try? await Task.sleep(for: .milliseconds(280))
                guard !Task.isCancelled else { return }
                withAnimation(MagnetiteMotion.collapse) {
                    windowState.isExpanded = false
                }
            }
        }
    }

    func handleDragEntered() {
        hoverTimer?.cancel()
        collapseTimer?.cancel()
        withAnimation(MagnetiteMotion.expand) {
            windowState.isDraggingOver = true
            windowState.isExpanded = true
        }
        folderHoldTimer?.cancel()
        folderHoldTimer = Task {
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled, windowState.isDraggingOver else { return }
            withAnimation(MagnetiteMotion.snap) {
                windowState.showFolderHold = true
            }
        }
    }

    func handleDragExited() {
        folderHoldTimer?.cancel()
        withAnimation(MagnetiteMotion.collapse) {
            windowState.isDraggingOver = false
            windowState.showFolderHold = false
        }
    }

    func showToast(title: String, subtitle: String? = nil) {
        withAnimation(MagnetiteMotion.snap) {
            windowState.toastMessage = title
            windowState.toastSubtitle = subtitle
        }
        Task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation(.easeOut(duration: 0.18)) {
                windowState.toastMessage = nil
                windowState.toastSubtitle = nil
            }
        }
    }

    func showDetachedMiniPlayer<Content: View>(rootView: Content) {
        windowState.isMiniPlayerDetached = true
        if miniPanel == nil {
            let mp = NotchPanel(
                contentRect: NSRect(x: 0, y: 0, width: 260, height: 68),
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            mp.isOpaque = false
            mp.backgroundColor = .clear
            mp.hasShadow = false
            mp.level = .floating
            mp.isMovableByWindowBackground = true
            mp.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            if let screen = activeScreen() {
                mp.setFrameOrigin(NSPoint(x: screen.visibleFrame.midX - 130, y: screen.visibleFrame.maxY - 120))
            }
            miniPanel = mp
        }
        miniPanel?.contentView = NSHostingView(rootView: rootView)
        clampMiniPlayerToVisibleBounds()
        miniPanel?.orderFrontRegardless()
    }

    func dockMiniPlayer() {
        windowState.isMiniPlayerDetached = false
        miniPanel?.orderOut(nil)
    }

    @objc func repositionPanels() {
        guard let screen = activeScreen(), let panel else { return }
        let hasNotch = screen.safeAreaInsets.top > 0
        windowState.hasHardwareNotch = hasNotch
        let width: CGFloat = 410
        let height: CGFloat = 250
        let x = screen.frame.midX - width / 2
        let y = screen.frame.maxY - height
        panel.setFrame(NSRect(x: x, y: y, width: width, height: height), display: true)
        clampMiniPlayerToVisibleBounds()
    }

    private func clampMiniPlayerToVisibleBounds() {
        guard let mp = miniPanel, let screen = mp.screen ?? activeScreen() else { return }
        var frame = mp.frame
        let vf = screen.visibleFrame
        frame.origin.x = min(max(frame.origin.x, vf.minX + 8), vf.maxX - frame.width - 8)
        frame.origin.y = min(max(frame.origin.y, vf.minY + 8), vf.maxY - frame.height - 8)
        mp.setFrame(frame, display: true)
    }

    private func activeScreen() -> NSScreen? {
        NSScreen.main ?? NSScreen.screens.first
    }
}
