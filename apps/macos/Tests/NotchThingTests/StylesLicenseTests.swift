#if !APPSTORE
import Foundation
import Testing
@testable import NotchThing

@Suite("Styles license")
struct StylesLicenseTests {
    private let saved = StylesLicense.Record(key: "NT-1", activationID: "act-0")

    @Test func acceptedKeyIsSavedAndSurvivesRestart() async {
        let polar = FakePolar(), vault = MemoryVault()
        polar.answers["activate"] = (200, FakePolar.activated())
        #expect(await StylesLicense.stub(polar, vault: vault).unlock(key: "  NT-1\n"))
        #expect(vault.record == .init(key: "NT-1", activationID: "act-1"))
        #expect(polar.bodies[0]["key"] == "NT-1")
        #expect(polar.bodies[0]["label"] == "Mac", "the Mac's own name is never sent")
        #expect(StylesLicense.stub(vault: vault).isUnlocked)
    }

    @Test func refusals() async {
        let cases: [(activate: (Int, String), validate: (Int, String)?, want: StylesLicense.Failure)] = [
            ((404, FakePolar.missing), nil, .wrongKey),
            ((422, "{}"), nil, .wrongKey),
            ((403, FakePolar.refused), (200, "{}"), .tooManyMacs),
            ((403, FakePolar.refused), (404, FakePolar.missing), .inactive),
            ((403, FakePolar.refused), (500, ""), .unavailable),
            ((404, "<html>Log in to Wi-Fi</html>"), nil, .unavailable),
            ((200, "<html>Log in to Wi-Fi</html>"), nil, .unavailable),
            ((429, ""), nil, .unavailable)
        ]
        for item in cases {
            let polar = FakePolar(), vault = MemoryVault()
            polar.answers["activate"] = item.activate
            polar.answers["validate"] = item.validate
            let license = StylesLicense.stub(polar, vault: vault)
            #expect(await license.unlock(key: "NT-1") == false)
            #expect(license.failure == item.want)
            #expect(!license.isUnlocked && vault.record == nil && !license.isWorking)
        }
    }

    @Test func offlineWhileUnlocking() async {
        let polar = FakePolar()
        polar.offline = true
        let license = StylesLicense.stub(polar)
        #expect(await license.unlock(key: "NT-1") == false)
        #expect(license.failure == .offline)
    }

    @Test func otherProductsKeyGivesItsPlaceBack() async {
        let polar = FakePolar()
        polar.answers = ["activate": (200, FakePolar.activated(benefit: "other")), "deactivate": (204, "")]
        let license = StylesLicense.stub(polar)
        #expect(await license.unlock(key: "NT-1") == false)
        #expect(license.failure == .wrongKey && polar.calls == ["activate", "deactivate"])
    }

    @Test func keychainFailureGivesThePlaceBack() async {
        let polar = FakePolar(), vault = MemoryVault()
        vault.accepts = false
        polar.answers = ["activate": (200, FakePolar.activated()), "deactivate": (204, "")]
        let license = StylesLicense.stub(polar, vault: vault)
        #expect(await license.unlock(key: "NT-1") == false)
        #expect(license.failure == .notSaved && polar.calls.last == "deactivate")
    }

    @Test func onlyPolarsOwnAnswerLocks() async {
        for (code, body) in [(500, ""), (429, ""), (404, "<html></html>"), (403, FakePolar.refused), (422, "{}")] {
            let polar = FakePolar(), vault = MemoryVault(saved)
            polar.answers["validate"] = (code, body)
            let license = StylesLicense.stub(polar, vault: vault)
            await license.refresh()
            #expect(license.isUnlocked && vault.record == saved, "\(code) must not lock")
        }
        let polar = FakePolar(), vault = MemoryVault(saved)
        polar.offline = true
        let license = StylesLicense.stub(polar, vault: vault)
        await license.refresh()
        #expect(license.isUnlocked)
    }

    @Test func refundLocksRemembersAndCanComeBack() async {
        let polar = FakePolar(), vault = MemoryVault(saved)
        polar.answers["validate"] = (404, FakePolar.missing)
        let license = StylesLicense.stub(polar, vault: vault)
        await license.refresh()
        #expect(license.status == .inactive)
        #expect(polar.bodies[0]["activation_id"] == "act-0")
        #expect(StylesLicense.stub(vault: vault).status == .inactive)
        polar.answers["validate"] = (200, "{}")
        await license.refresh()
        #expect(license.isUnlocked && vault.record == saved)
    }

    @Test func removingFreesThePlaceOrStaysUnlocked() async {
        let polar = FakePolar(), vault = MemoryVault(saved)
        let license = StylesLicense.stub(polar, vault: vault)
        polar.offline = true
        await license.removeFromThisMac()
        #expect(license.isUnlocked && license.failure == .notRemoved && vault.record == saved)
        polar.offline = false
        polar.answers["deactivate"] = (204, "")
        await license.removeFromThisMac()
        #expect(license.status == .locked && vault.record == nil && license.failure == nil)
    }

    @Test func buildsWithoutAShopSellNothingAndSkipTheKeychain() async {
        #expect(StylesShop(info: [:]) == nil)
        #expect(StylesShop(info: FakePolar.info.merging(["NTPolarCheckoutURL": "http://example.com"]) { $1 }) == nil)
        let license = StylesLicense(shop: nil, vault: MemoryVault(saved))
        #expect(!license.isUnlocked && !license.isForSale)
        #expect(await license.unlock(key: "NT-1") == false)
    }
}
#endif
