import AppKit
import SwiftUI

extension NotchPanelController {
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
        let hosting = NSHostingView(rootView: rootView)
        hosting.wantsLayer = true
        hosting.layer?.cornerRadius = MagnetiteRadius.overlay
        hosting.layer?.masksToBounds = true
        miniPanel?.contentView = hosting
        clampMiniPlayerToVisibleBounds()
        miniPanel?.orderFrontRegardless()
    }

    func dockMiniPlayer() {
        windowState.isMiniPlayerDetached = false
        miniPanel?.orderOut(nil)
        miniPanel?.contentView = nil
    }

    func clampMiniPlayerToVisibleBounds() {
        guard let mp = miniPanel, let screen = mp.screen ?? activeScreen() else { return }
        var frame = mp.frame
        let vf = screen.visibleFrame
        frame.origin.x = min(max(frame.origin.x, vf.minX + 8), vf.maxX - frame.width - 8)
        frame.origin.y = min(max(frame.origin.y, vf.minY + 8), vf.maxY - frame.height - 8)
        mp.setFrame(frame, display: true)
    }
}
