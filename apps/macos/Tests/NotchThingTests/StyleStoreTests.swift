import AppKit
import Foundation
import Testing
@testable import NotchThing

@Suite("Styles")
struct StyleStoreTests {
    /// Made-up styles: the ready-made ones are not in this repository.
    private final class Box {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("nt-styles-\(UUID().uuidString)")
        lazy var defaults = UserDefaults.temporary()
        var ready: URL { root.appendingPathComponent("ready") }
        var mine: URL { root.appendingPathComponent("mine") }
        init() throws {
            try FileManager.default.createDirectory(at: ready, withIntermediateDirectories: true)
            for (id, hex) in [("light", "#EEEEEE"), ("blue", "#2244CC")] {
                try Data(#"{"id":"\#(id)","name":"\#(id)","card":"\#(hex)"}"#.utf8).write(to: ready.appendingPathComponent("\(id).json"))
            }
        }
        func store(_ license: StylesLicense = .testUnlocked) -> StyleStore {
            StyleStore(readyMadeDirectory: ready, customDirectory: mine, license: license, defaults: defaults)
        }
        deinit { try? FileManager.default.removeItem(at: root) }
    }

    private func photo(_ gray: CGFloat, size: Int = 64) throws -> Data {
        let rep = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSColor(srgbRed: gray, green: gray, blue: gray, alpha: 1).setFill()
        NSRect(x: 0, y: 0, width: size, height: size).fill()
        NSGraphicsContext.restoreGraphicsState()
        return try #require(rep.representation(using: .png, properties: [:]))
    }

    @Test func lockedStylesAreOnlyShown() throws {
        let box = try Box(), store = box.store(.stub())
        store.choose("light")
        #expect(store.preview?.id == "light" && store.active.isStandard)
        #expect(box.defaults.string(forKey: StyleStore.selectionKey) == nil)
        store.choose("standard")
        #expect(store.preview == nil)
    }

    #if !APPSTORE
    @Test func unlockingAppliesThePreviewedStyle() async throws {
        let box = try Box(), polar = FakePolar()
        polar.answers["activate"] = (200, FakePolar.activated())
        let store = box.store(.stub(polar))
        store.choose("light")
        #expect(await store.unlock(key: "NT-1"))
        #expect(store.active.id == "light" && store.preview == nil)
        #expect(box.store().active.id == "light")
    }

    @Test func losingTheLicenseFallsBackAndReturns() async throws {
        let box = try Box(), polar = FakePolar(), vault = MemoryVault(.init(key: "k", activationID: "a"))
        let store = box.store(.stub(polar, vault: vault))
        store.choose("blue")
        polar.answers["validate"] = (404, FakePolar.missing)
        await store.license.refresh()
        #expect(store.active.isStandard && store.selectedID == "blue")
        polar.answers["validate"] = (200, "{}")
        await store.license.refresh()
        #expect(store.active.id == "blue")
    }
    #endif

    @Test func missingStyleFallsBackToStandard() throws {
        let box = try Box()
        box.defaults.set("gone", forKey: StyleStore.selectionKey)
        #expect(box.store().active.isStandard)
    }

    @Test func ownStyleSavesEditsAndDeletes() throws {
        let box = try Box(), store = box.store()
        var spec = StyleSpec(id: StyleFile.newID(), name: "Mine", card: .white)
        spec.finish = .photo
        spec.photoData = try photo(1)
        let saved = try store.save(spec)
        #expect(saved.photoData == nil && (saved.veil ?? 0) > 0.5, "a white photo needs a lot of darkening")
        store.choose(spec.id)
        #expect(box.store().active.name == "Mine")
        var edited = saved
        edited.finish = .plain
        try store.save(edited)
        #expect(try FileManager.default.contentsOfDirectory(atPath: box.mine.path).count == 1, "the old photo is removed")
        store.delete(spec.id)
        #expect(store.active.isStandard)
        #expect(try FileManager.default.contentsOfDirectory(atPath: box.mine.path).isEmpty)
    }

    @Test func sharedFileRoundTrip() throws {
        let box = try Box(), store = box.store()
        var spec = StyleSpec(id: StyleFile.newID(), name: "Shared", card: .white)
        spec.finish = .photo
        spec.photoData = try photo(0.5)
        let saved = try store.save(spec)
        let file = box.root.appendingPathComponent("a.notchstyle")
        try StyleFile.export(saved, photoDirectory: box.mine).write(to: file)
        store.importFile(file)
        #expect(store.importProblem == nil && store.custom.count == 2)
        #expect(store.active.name == "Shared" && store.active.photo != nil && store.active.id != spec.id)
    }

    @Test func sharedFilesAreNotTrusted() throws {
        let sneaky = Data(##"{"id":"../../x","name":"A\nB   ","card":"#101010","ink":"#111111","veil":0,"photo":"../secret.jpg","cornerRadius":900,"order":0}"##.utf8)
        let spec = try StyleFile.parse(sneaky)
        #expect(spec.id.hasPrefix("mine-") && spec.name == "A B" && spec.photo == nil)
        #expect(spec.ink == nil && spec.veil == nil && spec.cornerRadius == nil && spec.order == nil)
        #expect(throws: StyleFileError.unreadable) { try StyleFile.parse(Data("hello".utf8)) }
        #expect(throws: StyleFileError.tooNew) { try StyleFile.parse(Data(#"{"version":99,"future":true}"#.utf8)) }
        #expect(throws: StyleFileError.tooLarge) { try StyleFile.parse(Data(count: StyleFile.maxBytes + 1)) }
        #expect(throws: StyleFileError.badPhoto) { try StyleFile.parse(Data(##"{"id":"a","name":"a","card":"#101010","finish":"photo","photoData":"AAAA"}"##.utf8)) }
    }

    @Test("Any card color or photo keeps text and status colors readable")
    func textIsAlwaysReadable() throws {
        func check(_ style: NotchStyle, _ what: String) throws {
            let base = try #require(style.base)
            #expect(base.ink.contrast(with: base.worst) >= 4.5, "\(what) ink")
            for (token, color) in base.tokens {
                #expect(color.contrast(with: base.worst) >= 4.45, "\(what) \(token)")
            }
        }
        for r in stride(from: 0.0, through: 1, by: 0.2) {
            for g in stride(from: 0.0, through: 1, by: 0.2) {
                for b in stride(from: 0.0, through: 1, by: 0.2) {
                    for finish in [StyleSpec.Finish.plain, .brushed] {
                        var spec = StyleSpec(id: "x", name: "x", card: StyleColor(red: r, green: g, blue: b))
                        spec.finish = finish
                        try check(NotchStyle(spec: spec), "\(r) \(g) \(b) \(finish)")
                    }
                }
            }
        }
        for gray in [0.0, 0.5, 1.0] {
            var spec = StyleSpec(id: "p", name: "p", card: .white)
            spec.finish = .photo
            spec.photoData = try photo(gray)
            try check(NotchStyle(spec: spec), "photo \(gray)")
        }
    }

    /// Runs only where the private styles are present.
    @Test func shippedStyles() throws {
        let shipped = HUDFixture.repoRoot.appendingPathComponent("private/styles")
        guard FileManager.default.fileExists(atPath: shipped.path) else { return }
        let store = StyleStore(readyMadeDirectory: shipped, customDirectory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), license: .testUnlocked, defaults: try Box().defaults)
        #expect(store.readyMade.count == 9)
        for spec in store.readyMade {
            let style = store.drawable(spec), base = try #require(style.base)
            #expect((spec.finish == .photo) == (style.photo != nil))
            for (token, color) in base.tokens { #expect(color.contrast(with: base.worst) >= 4.5, "\(spec.name) \(token)") }
            #expect(base.accent.contrast(with: base.worst) >= 3)
        }
    }
}
