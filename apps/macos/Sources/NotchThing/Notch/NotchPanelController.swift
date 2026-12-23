import AppKit
import SwiftUI

final class NotchPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@Observable
final class NotchWindowState {
    var isExpanded: Bool = false {
        didSet {
            if !oldValue, isExpanded {
                onDidExpand?()
            }
        }
    }
    var isDraggingOver: Bool = false
    var showFolderHold: Bool = false
    var toastMessage: String?
    var toastSubtitle: String?
    var toastTrack: TrackRecord?
    var toastKind: NotchToastKind = .success
    var toastShowPlayAction: Bool = true
    var toastID = UUID()
    var isMiniPlayerDetached: Bool = false
    var hasHardwareNotch: Bool = false
    var hardwareNotchHeight: CGFloat = 32
    var hardwareNotchWidth: CGFloat = 186
    var isInteractionLocked: Bool = false
    var isPinnedOpen: Bool = false
    var isInSubView: Bool = false
    var coach: OnboardingTour?
    @ObservationIgnored var onDidExpand: (() -> Void)?
}

final class NotchPanelController: NSObject {
    var onExpand: (() -> Void)?
    private(set) var panel: NotchPanel?
    private var miniPanel: NotchPanel?
    private let windowState: NotchWindowState
    nonisolated(unsafe) private var hoverTimer: Task<Void, Never>?
    nonisolated(unsafe) private var collapseTimer: Task<Void, Never>?
    nonisolated(unsafe) private var folderHoldTimer: Task<Void, Never>?
    nonisolated(unsafe) private var toastTask: Task<Void, Never>?
    nonisolated(unsafe) private var cursorFollowTimer: Task<Void, Never>?
    private var lastCursorScreenID: CGDirectDisplayID?
    private var isPointerInside = false
    nonisolated(unsafe) private var outsideClickMonitor: Any?
    nonisolated(unsafe) private var localClickMonitor: Any?
    nonisolated(unsafe) private var defaultObservers: [NSObjectProtocol] = []
    nonisolated(unsafe) private var workspaceObservers: [NSObjectProtocol] = []

    init(windowState: NotchWindowState) {
        self.windowState = windowState
        super.init()
        windowState.onDidExpand = { [weak self] in
            self?.handleExpandedTransition()
        }
        registerObservers()
    }

    deinit {
        hoverTimer?.cancel()
        collapseTimer?.cancel()
        folderHoldTimer?.cancel()
        toastTask?.cancel()
        cursorFollowTimer?.cancel()
        if let m = outsideClickMonitor { NSEvent.removeMonitor(m); outsideClickMonitor = nil }
        if let m = localClickMonitor { NSEvent.removeMonitor(m); localClickMonitor = nil }
        for token in defaultObservers { NotificationCenter.default.removeObserver(token) }
        let wsCenter = NSWorkspace.shared.notificationCenter
        for token in workspaceObservers { wsCenter.removeObserver(token) }
    }

    private func registerObservers() {
        let nc = NotificationCenter.default
        defaultObservers = [
            nc.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.repositionPanels() }
            },
            nc.addObserver(forName: .notchLayoutSettingsChanged, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.repositionPanels() }
            },
            nc.addObserver(forName: Notification.Name("nt.toggleNotchHUD"), object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.toggleNotchExpansion() }
            }
        ]
        let ws = NSWorkspace.shared.notificationCenter
        workspaceObservers = [
            ws.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.repositionPanels() }
            },
            ws.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in
                    self?.cursorFollowTimer?.cancel()
                    self?.cursorFollowTimer = nil
                }
            },
            ws.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.updateCursorFollowMonitoring() }
            }
        ]
    }

    private func handleExpandedTransition() {
        onExpand?()
        if !windowState.isDraggingOver {
            panel?.makeKeyAndOrderFront(nil)
        }
    }

    func expandAndFocus() {
        hoverTimer?.cancel()
        collapseTimer?.cancel()
        withAnimation(MagnetiteMotion.expand) {
            windowState.isExpanded = true
        }
        panel?.makeKeyAndOrderFront(nil)
    }

    @objc private func toggleNotchExpansion() {
        if windowState.isExpanded {
            collapseNotch()
        } else {
            expandAndFocus()
        }
    }

    func showNotchPanel<Content: View>(rootView: Content) {
        if panel == nil {
            let p = NotchPanel(
                contentRect: NSRect(x: 0, y: 0, width: 470, height: 310),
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
        installOutsideClickMonitorIfNeeded()
    }

    func collapseNotch() {
        hoverTimer?.cancel()
        collapseTimer?.cancel()
        withAnimation(MagnetiteMotion.collapse) {
            windowState.isPinnedOpen = false
            windowState.isInSubView = false
            windowState.isExpanded = false
        }
    }

    private func installOutsideClickMonitorIfNeeded() {
        if outsideClickMonitor == nil {
            outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
                Task { @MainActor in self?.handleOutsideClickIfNeeded() }
            }
        }
        if localClickMonitor == nil {
            localClickMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
                Task { @MainActor in self?.handleOutsideClickIfNeeded() }
                return event
            }
        }
    }

    @MainActor
    private func handleOutsideClickIfNeeded() {
        guard windowState.isExpanded, !windowState.isPinnedOpen, !windowState.isInteractionLocked else { return }
        let hoverEnabled = UserDefaults.standard.object(forKey: "nmp.hoverToExpand") as? Bool ?? true
        guard !hoverEnabled || windowState.isInSubView else { return }
        if let frame = panel?.frame, frame.contains(NSEvent.mouseLocation) { return }
        collapseNotch()
    }

    func handleHoverChanged(_ hovering: Bool) {
        isPointerInside = hovering
        hoverTimer?.cancel()
        collapseTimer?.cancel()
        let hoverEnabled = UserDefaults.standard.object(forKey: "nmp.hoverToExpand") as? Bool ?? true
        let hoverDelay = Int(NotchSettingsDefaults.double(forKey: NotchSettingsKey.hoverDelayMs, fallback: NotchSettingsDefaults.hoverDelayMs))
        if hovering {
            guard hoverEnabled else { return }
            hoverTimer = Task {
                try? await Task.sleep(for: .milliseconds(hoverDelay))
                guard !Task.isCancelled else { return }
                withAnimation(MagnetiteMotion.expand) {
                    windowState.isExpanded = true
                }
            }
        } else {
            scheduleCollapse()
        }
    }

    private func scheduleCollapse(forceHover: Bool = false) {
        collapseTimer?.cancel()
        let hoverEnabled = UserDefaults.standard.object(forKey: "nmp.hoverToExpand") as? Bool ?? true
        guard forceHover || hoverEnabled,
              !windowState.isDraggingOver,
              !windowState.isInteractionLocked,
              !windowState.isPinnedOpen,
              !windowState.isInSubView else { return }
        let collapseDelay = Int(NotchSettingsDefaults.double(forKey: NotchSettingsKey.collapseDelayMs, fallback: NotchSettingsDefaults.collapseDelayMs))
        collapseTimer = Task {
            try? await Task.sleep(for: .milliseconds(collapseDelay))
            guard !Task.isCancelled, !windowState.isInSubView, !windowState.isPinnedOpen, !windowState.isDraggingOver else { return }
            withAnimation(MagnetiteMotion.collapse) {
                windowState.isExpanded = false
            }
        }
    }

    func handleDragEntered() {
        hoverTimer?.cancel()
        collapseTimer?.cancel()
        folderHoldTimer?.cancel()
        withAnimation(MagnetiteMotion.expand) {
            windowState.isDraggingOver = true
            windowState.isExpanded = true
        }
        folderHoldTimer = Task {
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled, windowState.isDraggingOver else { return }
            withAnimation(MagnetiteMotion.primitive) {
                windowState.showFolderHold = true
            }
        }
    }

    func handleDragExited() {
        folderHoldTimer?.cancel()
        folderHoldTimer = nil
        withAnimation(MagnetiteMotion.collapse) {
            windowState.isDraggingOver = false
            windowState.showFolderHold = false
        }
        if !isPointerInside && !windowState.isPinnedOpen {
            scheduleCollapse(forceHover: true)
        }
    }

    func showToast(
        title: String,
        subtitle: String? = nil,
        track: TrackRecord? = nil,
        kind: NotchToastKind = .success,
        showPlayAction: Bool = true
    ) {
        toastTask?.cancel()
        withAnimation(MagnetiteMotion.snap) {
            windowState.toastID = UUID()
            windowState.toastMessage = title
            windowState.toastSubtitle = subtitle
            windowState.toastTrack = track
            windowState.toastKind = kind
            windowState.toastShowPlayAction = showPlayAction
        }
        let dismissSeconds: Double = switch kind {
        case .resolving: 12.0
        case .error: 3.4
        default: 3.0
        }
        toastTask = Task {
            try? await Task.sleep(for: .seconds(dismissSeconds))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.18)) {
                windowState.toastMessage = nil
                windowState.toastSubtitle = nil
                windowState.toastTrack = nil
                windowState.toastKind = .success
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

    @objc func repositionPanels() {
        guard let screen = activeScreen(), let panel else { return }
        let hasNotch = screen.safeAreaInsets.top > 0
        windowState.hasHardwareNotch = hasNotch
        if hasNotch {
            windowState.hardwareNotchHeight = max(30, screen.safeAreaInsets.top)
            if let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
                windowState.hardwareNotchWidth = max(120, screen.frame.width - left.width - right.width)
            }
        }

        let hideFS = NotchSettingsDefaults.bool(
            forKey: NotchSettingsKey.hideInFullScreen,
            fallback: NotchSettingsDefaults.hideInFullScreen
        )
        panel.collectionBehavior = hideFS
            ? [.canJoinAllSpaces, .ignoresCycle]
            : [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]

        let hideShare = NotchSettingsDefaults.bool(
            forKey: NotchSettingsKey.hideInScreenShare,
            fallback: NotchSettingsDefaults.hideInScreenShare
        )
        panel.sharingType = hideShare ? .none : .readOnly
        miniPanel?.sharingType = hideShare ? .none : .readOnly

        let expandedWidth = CGFloat(NotchSettingsDefaults.double(
            forKey: NotchSettingsKey.expandedWidth,
            fallback: NotchSettingsDefaults.expandedWidth
        ))
        let layoutMode = NotchSettingsDefaults.string(
            forKey: NotchSettingsKey.hudLayoutMode,
            fallback: NotchSettingsDefaults.hudLayoutMode
        )
        let desiredWidth = NotchLayoutGeometry.desiredPanelWidth(layoutMode: layoutMode, expandedWidth: expandedWidth)
        let width: CGFloat = min(screen.frame.width - 32, desiredWidth)
        let height: CGFloat = windowState.coach == nil ? 330 : 560 // coach card rides under the HUD

        let style = NotchSettingsDefaults.string(forKey: NotchSettingsKey.notchStyle, fallback: NotchSettingsDefaults.notchStyle)
        let isPill = !NotchLayoutGeometry.useNotchStyle(notchStyle: style, hasHardwareNotch: hasNotch)
        let align = NotchSettingsDefaults.string(forKey: NotchSettingsKey.pillAlignment, fallback: NotchSettingsDefaults.pillAlignment)
        let hOffset = CGFloat(NotchSettingsDefaults.double(
            forKey: NotchSettingsKey.horizontalOffset,
            fallback: NotchSettingsDefaults.horizontalOffset
        ))
        let x = NotchLayoutGeometry.panelX(
            screenFrame: screen.frame,
            panelWidth: width,
            pillAlignment: isPill ? align : nil,
            horizontalOffset: hOffset
        )
        let hasMenuBar = (screen.frame.maxY - screen.visibleFrame.maxY) > 0
        let topAnchorY = (isPill && hasMenuBar) ? screen.visibleFrame.maxY : screen.frame.maxY
        let y = topAnchorY - height
        panel.setFrame(NSRect(x: x, y: y, width: width, height: height), display: true)
        lastCursorScreenID = screenDisplayID(screen)
        clampMiniPlayerToVisibleBounds()
        updateCursorFollowMonitoring()
    }

    private func updateCursorFollowMonitoring() {
        let placement = NotchSettingsDefaults.string(
            forKey: NotchSettingsKey.displayPlacement,
            fallback: NotchSettingsDefaults.displayPlacement
        )
        if placement == "cursor" {
            guard cursorFollowTimer == nil else { return }
            cursorFollowTimer = Task { [weak self] in
                while !Task.isCancelled {
                    try? await Task.sleep(for: .milliseconds(350))
                    guard !Task.isCancelled, let self else { break }
                    guard !self.windowState.isExpanded, !self.windowState.isDraggingOver else { continue }
                    let mouse = NSEvent.mouseLocation
                    if let hit = NSScreen.screens.first(where: { $0.frame.contains(mouse) }),
                       self.screenDisplayID(hit) != self.lastCursorScreenID {
                        self.repositionPanels()
                    }
                }
            }
        } else {
            cursorFollowTimer?.cancel()
            cursorFollowTimer = nil
        }
    }

    private func screenDisplayID(_ screen: NSScreen) -> CGDirectDisplayID? {
        if let direct = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID {
            return direct
        }
        return (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber).map { CGDirectDisplayID($0.uint32Value) }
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
        let placement = NotchSettingsDefaults.string(
            forKey: NotchSettingsKey.displayPlacement,
            fallback: NotchSettingsDefaults.displayPlacement
        )
        switch placement {
        case "cursor":
            let mouse = NSEvent.mouseLocation
            if let hit = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) {
                return hit
            }
        case "builtin":
            if let builtin = NSScreen.screens.first(where: {
                guard let id = screenDisplayID($0) else { return false }
                return CGDisplayIsBuiltin(id) != 0
            }) {
                return builtin
            }
            return NSScreen.screens.first
        default:
            break
        }
        return NSScreen.screens.first ?? NSScreen.main
    }
}
