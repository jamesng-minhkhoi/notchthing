import AppKit
import SwiftUI
import Testing
@testable import NotchThing

@Suite("RenderProof")
struct RenderProofTests {
    private func pluginDir(_ name: String) -> URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("plugins").appendingPathComponent(name)
    }

    private func save<V: View>(_ view: V, _ name: String) {
        guard let dir = ProcessInfo.processInfo.environment["NT_RENDER_DIR"] else { return }
        let r = ImageRenderer(content: view.environment(\.colorScheme, .dark))
        r.scale = 2
        guard let img = r.nsImage, let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else { return }
        try? png.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
    }

    @Test func render() throws {
        let res = FileManager.default.temporaryDirectory.appendingPathComponent("nt-icons.bundle")
        try? FileManager.default.createDirectory(at: res, withIntermediateDirectories: true)
        let assets = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("assets")
        for (src, dst) in [("AppIcon.icns", "AppIcon.icns"), ("app-icons/AppIcon-Dusk.icns", "AppIcon-Dusk.icns"), ("app-icons/AppIcon-Pill.icns", "AppIcon-Pill.icns")] {
            try? FileManager.default.copyItem(at: assets.appendingPathComponent(src), to: res.appendingPathComponent(dst))
        }
        if let b = Bundle(url: res) { AppIconManager.resourceBundle = b }
        defer { AppIconManager.resourceBundle = .main }
        let rt = PluginRuntimeCoordinator()
        for p in ["focus-timer", "agent-monitor", "file-shelf"] { _ = try rt.host.loadPlugin(from: pluginDir(p), autoApprovePermissions: true) }
        let stage = OnboardingSetupStage(step: 1, isPill: false, pluginRuntime: rt, entries: rt.registryEntries)
        save(stage.frame(width: 352, height: 596), "stage1")
        save(OnboardingSetupStage(step: 2, isPill: true, pluginRuntime: rt, entries: rt.registryEntries).frame(width: 352, height: 596), "stage2-pill")
        save(OnboardingView(pluginRuntime: rt, onSkipTour: {}, onStartTour: {}), "setup1")
        // ImageRenderer skips ScrollView content, so render the plugin rows on their own.
        let official = rt.registryEntries.filter { $0.official == true || $0.builtIn == true }
        save(SettingsGroupBox {
            ForEach(Array(official.enumerated()), id: \.element.id) { i, e in
                OnboardingRow(symbol: rt.manifestForOptions(entry: e)?.icon ?? "puzzlepiece.extension", title: e.name, subtitle: e.description, isLast: i == official.count - 1) {
                    SettingsSwitch(label: e.name, isOn: .constant(rt.isPluginEnabled(e.id)))
                }
            }
        }.frame(width: 356).padding(20).background(SettingsPalette.paper), "rows")
        let state = NotchWindowState()
        for (name, trusted, steps) in [("coach3", true, 0), ("coach4a", false, 1), ("coach4b", true, 1), ("coach5", true, 2), ("coachDone", true, 3)] {
            let tour = OnboardingTour(windowState: state, context: .init(isPill: false, hoverToExpand: true, hasDropTarget: true, canTrySample: true, enabledCount: 4), trustCheck: { trusted })
            tour.start()
            for _ in 0..<steps { tour.notNow() }
            save(OnboardingCoachCard(tour: tour).padding(30).background(Color(red: 0.2, green: 0.25, blue: 0.6)), name)
            tour.finish()
        }
        save(SettingsAppIconSection().frame(width: 520).padding(.vertical, 20).background(SettingsPalette.paper), "appicon")
    }
}
