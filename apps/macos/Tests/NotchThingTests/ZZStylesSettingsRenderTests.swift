#if !APPSTORE
import AppKit
import SwiftUI
import Testing
@testable import NotchThing

/// Pictures of every state of Appearance › Styles. Runs only with `NT_RENDER_DIR` and `NT_STYLES_DIR`.
@Suite("StylesSettingsRender")
struct StylesSettingsRenderTests {
    @Test func renderStates() async throws {
        let env = ProcessInfo.processInfo.environment
        guard env["NT_RENDER_DIR"] != nil, let dir = env["NT_STYLES_DIR"] else { return }
        let runtime = PluginRuntimeCoordinator(appSupportRootURL: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        let updates = UpdateManager()

        func store(_ license: StylesLicense, mine: Bool = false) throws -> StyleStore {
            let store = StyleStore(
                readyMadeDirectory: URL(fileURLWithPath: dir),
                customDirectory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString),
                license: license, defaults: .temporary()
            )
            if mine {
                var spec = StyleSpec.blank
                spec.name = "Racing green"
                try store.save(spec)
            }
            return store
        }
        func shot(_ name: String, _ store: StyleStore, size: CGSize = SettingsAndLicenseView.defaultSize) async {
            let view = SettingsAndLicenseView(pluginRuntime: runtime, updateManager: updates, styles: store, selectedCategory: .appearance)
            HUDRenderTests.write(await HUDRenderTests.png(view, size: size, settle: 1000), "set-\(name)")
        }
        let saved = StylesLicense.Record(key: "k", activationID: "a")

        await shot("locked", try store(.stub()))
        let trying = try store(.stub())
        trying.choose("porcelain")
        await shot("preview", trying)
        trying.choose("porcelain")
        await shot("preview-min", trying, size: SettingsAndLicenseView.minSize)
        let unlocked = try store(.testUnlocked, mine: true)
        unlocked.choose(unlocked.custom[0].id)
        await shot("mine", unlocked)
        unlocked.choose("pocket-lcd")
        await shot("in-use", unlocked)
        await shot("inactive", try store(.stub(vault: MemoryVault(.init(key: "k", activationID: "a", inactive: true)))))
        let free = try store(StylesLicense(shop: nil, vault: MemoryVault()))
        free.choose("dusk")
        await shot("no-shop", free)

        // Every license answer, on the rows alone.
        for (name, polar) in Self.answers() {
            let license = StylesLicense.stub(polar, vault: MemoryVault(name == "remove-offline" ? saved : nil))
            if name == "remove-offline" { await license.removeFromThisMac() } else if name != "enter" { _ = await license.unlock(key: "NT-7F3A-91C2") }
            let styles = try store(license)
            let rows = SettingsGroupBox { StyleLicenseRows(styles: styles, enteringKey: name != "remove-offline", key: name == "enter" ? "" : "NT-7F3A-91C2") }
                .padding(12).frame(width: 400).background(SettingsPalette.paper).preferredColorScheme(.dark)
            HUDRenderTests.write(await HUDRenderTests.png(rows, size: CGSize(width: 400, height: 190), settle: 500), "key-\(name)")
        }

        // The editor: colors, photo, and an accent nobody could see.
        for (name, license, change) in Self.edits(photo: try Data(contentsOf: URL(fileURLWithPath: dir).appendingPathComponent("ember.jpg"))) {
            let styles = try store(license)
            var spec = StyleSpec.blank
            change(&spec)
            let view = HStack(spacing: 0) {
                StyleEditorPane(styles: styles, original: spec) {}.padding(.top, 20).frame(width: 440)
                SettingsStagePanel { SettingsAppearanceStage(previewExpanded: .constant(true), styles: styles) }
            }.background(SettingsPalette.paper).preferredColorScheme(.dark)
            HUDRenderTests.write(await HUDRenderTests.png(view, size: CGSize(width: 860, height: 560), settle: 900), "edit-\(name)")
        }
    }

    private static func answers() -> [(String, FakePolar)] {
        func polar(_ activate: (Int, String), _ validate: (Int, String) = (500, "")) -> FakePolar {
            let fake = FakePolar()
            fake.answers = ["activate": activate, "validate": validate]
            return fake
        }
        let offline = FakePolar(), removing = FakePolar()
        offline.offline = true
        removing.offline = true
        return [
            ("enter", polar((500, ""))), ("wrong", polar((404, FakePolar.missing))), ("three-macs", polar((403, FakePolar.refused), (200, "{}"))),
            ("refunded", polar((403, FakePolar.refused), (404, FakePolar.missing))), ("offline", offline), ("down", polar((500, ""))), ("remove-offline", removing)
        ]
    }

    private static func edits(photo: Data) -> [(String, StylesLicense, (inout StyleSpec) -> Void)] {
        [
            ("colors", .testUnlocked, { $0.name = "Racing green" }),
            ("photo-locked", .stub(), { $0.finish = .photo; $0.photoData = photo; $0.gauges = .segments }),
            ("bad-accent", .testUnlocked, { $0.finish = .plain; $0.card = StyleColor(hex: "#E9DFCB") ?? .white })
        ]
    }
}
#endif
