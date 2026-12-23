import AppKit
import SwiftUI
import Testing
@testable import NotchThing

/// The stage draws past its frame (wallpaper blobs, wide HUD samples). Its hit area must not:
/// a stage that swallows clicks made Get plugins, toggles and the old rail look dead.
@Suite("SettingsHitTest")
struct SettingsHitTestTests {
    @MainActor private final class Hits { var count = 0 }

    @MainActor private func click(_ win: NSWindow, _ x: CGFloat, _ yTop: CGFloat) async {
        let pt = NSPoint(x: x, y: (win.contentView?.bounds.height ?? 0) - yTop)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            if let e = NSEvent.mouseEvent(with: type, location: pt, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                          windowNumber: win.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1) {
                win.sendEvent(e)
            }
            try? await Task.sleep(for: .milliseconds(20))
        }
        try? await Task.sleep(for: .milliseconds(60))
    }

    /// A full-height button fills the column left of the stage; every click beside the stage must reach it.
    @MainActor private func assertColumnClickable<Stage: View>(_ name: String, stage: Stage) async {
        let hits = Hits()
        let root = HStack(spacing: 0) {
            Button { hits.count += 1 } label: { Color.gray }
                .buttonStyle(.plain)
                .frame(width: 600)
            stage.padding(12)
        }
        let win = NSWindow(contentRect: NSRect(origin: .zero, size: SettingsAndLicenseView.defaultSize),
                           styleMask: [.titled, .fullSizeContentView], backing: .buffered, defer: false)
        win.contentView = FirstClickHostingView(rootView: AnyView(root))
        win.orderFrontRegardless()
        win.makeKey()
        try? await Task.sleep(for: .milliseconds(500))
        let points: [(CGFloat, CGFloat)] = [(590, 60), (590, 330), (590, 600), (450, 120), (450, 330), (300, 330)]
        for (x, y) in points { await click(win, x, y) }
        #expect(hits.count == points.count, "\(name) stage swallowed \(points.count - hits.count) of \(points.count) column clicks")
        win.orderOut(nil)
    }

    @Test @MainActor func stagesNeverTakeColumnClicks() async {
        let rt = PluginRuntimeCoordinator()
        let um = UpdateManager()
        for category in SettingsCategory.allCases {
            await assertColumnClickable(category.rawValue, stage: SettingsPaneStage(category: category, pluginRuntime: rt, updateManager: um, styles: .shared, pinDrag: .constant(PinDragState())))
        }
        for step in [1, 2] {
            await assertColumnClickable("Onboarding step \(step)", stage: OnboardingSetupStage(step: step, isPill: false, pluginRuntime: rt, entries: rt.registryEntries))
        }
    }
}
