import AppKit
import SwiftUI

/// Hosts the setup window (steps 1–2). Closing it any way marks onboarding as seen;
/// "Show me around" closes it and hands off to the notch tour.
final class OnboardingWindowController: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private let seenKey = "nt.onboardingV3Seen"

    var shouldShowOnLaunch: Bool {
        !UserDefaults.standard.bool(forKey: seenKey)
    }

    func windowWillClose(_ notification: Notification) {
        UserDefaults.standard.set(true, forKey: seenKey)
    }

    func show(pluginRuntime: PluginRuntimeCoordinator, onStartTour: @escaping () -> Void) {
        let root = OnboardingView(
            pluginRuntime: pluginRuntime,
            onSkipTour: { [weak self] in self?.window?.close() },
            onStartTour: { [weak self] in
                self?.window?.close()
                onStartTour()
            }
        )
        if window == nil {
            let size = OnboardingView.size
            let win = NSWindow(
                contentRect: NSRect(origin: .zero, size: size),
                styleMask: [.titled, .closable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            win.title = "Welcome to NotchThing"
            win.titleVisibility = .hidden
            win.titlebarAppearsTransparent = true
            win.appearance = NSAppearance(named: .darkAqua)
            win.backgroundColor = NSColor(red: 16 / 255, green: 18 / 255, blue: 15 / 255, alpha: 1)
            win.isReleasedWhenClosed = false
            win.delegate = self
            win.level = .floating
            window = win
        }
        // Fresh root each time: Welcome Guide… always starts at step 1 with current choices.
        let hosting = FirstClickHostingView(rootView: AnyView(root))
        hosting.safeAreaRegions = []
        window?.contentView = hosting
        window?.center()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
