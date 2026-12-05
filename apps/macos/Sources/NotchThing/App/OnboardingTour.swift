import AppKit
import SwiftUI

/// Steps 3–5 of onboarding, taught on the real notch. One persistent coach card sits under the
/// HUD (`NotchWindowState.coach`); each step completes when the person does the thing.
/// Plugin-agnostic: it only reads HUD state (expand, toast) and the ⌥N notification.
@Observable
final class OnboardingTour {
    enum Step: Int { case hover = 3, hotkey = 4, drop = 5, done = 6 }

    struct Context {
        var isPill: Bool
        var hoverToExpand: Bool
        var hasDropTarget: Bool
        var canTrySample: Bool
        var enabledCount: Int
    }

    private(set) var step: Step = .hover
    private(set) var isTrusted: Bool
    private(set) var dropFailed = false
    private(set) var keysPressed = false
    let context: Context

    @ObservationIgnored var onTrySample: () -> Void = {}
    @ObservationIgnored var onOpenSettings: () -> Void = {}
    @ObservationIgnored var onTrustGranted: () -> Void = {}
    @ObservationIgnored var onEnd: () -> Void = {}

    @ObservationIgnored private let windowState: NotchWindowState
    @ObservationIgnored private let trustCheck: () -> Bool
    @ObservationIgnored private var lastToastID: UUID
    @ObservationIgnored private var isRunning = false
    @ObservationIgnored nonisolated(unsafe) private var hotkeyObserver: NSObjectProtocol?
    @ObservationIgnored nonisolated(unsafe) private var trustPoll: Task<Void, Never>?

    init(windowState: NotchWindowState, context: Context, trustCheck: @escaping () -> Bool = { GlobalShortcutManager.isAccessibilityTrusted }) {
        self.windowState = windowState
        self.context = context
        self.trustCheck = trustCheck
        self.isTrusted = trustCheck()
        self.lastToastID = windowState.toastID
    }

    deinit {
        trustPoll?.cancel()
        if let hotkeyObserver { NotificationCenter.default.removeObserver(hotkeyObserver) }
    }

    var counter: String { "\(min(step.rawValue, 5)) / 5" }

    func start() {
        guard !isRunning else { return }
        isRunning = true
        hotkeyObserver = NotificationCenter.default.addObserver(forName: Notification.Name("nt.toggleNotchHUD"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.hotkeyFired() }
        }
        track()
    }

    // MARK: - Actions (every button in the card)

    func allowAccessibility() {
        GlobalShortcutManager.requestAccessibilityPermission()
        startTrustPoll()
    }

    func notNow() {
        switch step {
        case .hover: advance(to: .hotkey)
        case .hotkey: advance(to: .drop)
        case .drop: advance(to: .done)
        case .done: finish()
        }
    }

    func trySample() {
        dropFailed = false
        onTrySample()
    }

    func openSettings() {
        onOpenSettings()
        finish()
    }

    func finish() {
        guard isRunning else { return }
        isRunning = false
        trustPoll?.cancel()
        if let hotkeyObserver { NotificationCenter.default.removeObserver(hotkeyObserver) }
        hotkeyObserver = nil
        onEnd()
    }

    // MARK: - Step logic

    /// Re-reads HUD state; public so tests can drive it without the observation loop.
    func evaluate() {
        guard isRunning else { return }
        if step == .hover, windowState.isExpanded {
            advance(to: .hotkey)
        }
        guard windowState.toastID != lastToastID, windowState.toastMessage != nil else { return }
        lastToastID = windowState.toastID
        guard step == .drop else { return }
        switch windowState.toastKind {
        case .success, .duplicate, .batch: advance(to: .done)
        case .error: withAnimation(MagnetiteMotion.snap) { dropFailed = true }
        case .resolving: break
        }
    }

    func hotkeyFired() {
        guard isRunning, step == .hotkey else { return }
        withAnimation(MagnetiteMotion.primitive) { keysPressed = true }
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(140))
            withAnimation(MagnetiteMotion.primitive) { self?.keysPressed = false }
        }
        advance(to: .drop)
    }

    private func advance(to next: Step) {
        let target: Step = (next == .drop && !context.hasDropTarget) ? .done : next
        withAnimation(MagnetiteMotion.subviewSlide) {
            step = target
            dropFailed = false
        }
        if target == .hotkey, !isTrusted { startTrustPoll() }
        if target != .hotkey { trustPoll?.cancel() }
    }

    private func track() {
        withObservationTracking {
            _ = windowState.isExpanded
            _ = windowState.toastID
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self, self.isRunning else { return }
                self.evaluate()
                self.track()
            }
        }
    }

    /// System Settings never activates this accessory app on return, so poll while 4a shows.
    private func startTrustPoll() {
        trustPoll?.cancel()
        trustPoll = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                if self.trustCheck() {
                    withAnimation(MagnetiteMotion.subviewSlide) { self.isTrusted = true }
                    self.onTrustGranted()
                    return
                }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }
}
