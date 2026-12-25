#if !APPSTORE
import AppKit
import Foundation
import Observation

/// Whether this Mac may wear paid styles. Bought once, checked with Polar when a key is entered, then
/// remembered in the Keychain. Being offline never locks anything; only Polar saying the key is gone does.
@Observable
final class StylesLicense {
    enum Status: Equatable { case locked, unlocked, inactive }
    enum Failure: Equatable { case wrongKey, tooManyMacs, inactive, offline, unavailable, notSaved, notRemoved }

    /// What is kept on this Mac. The key is never shown again or logged.
    struct Record: Codable, Equatable {
        var key: String
        var activationID: String
        var inactive = false
    }

    private(set) var status: Status = .locked { didSet { if status != oldValue { onChange?() } } }
    private(set) var failure: Failure?
    private(set) var isWorking = false

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let shop: StylesShop?
    @ObservationIgnored private let vault: StylesVault
    @ObservationIgnored private let send: PolarClient.Send

    init(shop: StylesShop? = .bundled, vault: StylesVault = KeychainStylesVault(), send: @escaping PolarClient.Send = PolarClient.overNetwork) {
        self.shop = shop
        self.vault = vault
        self.send = send
        #if DEBUG
        if ProcessInfo.processInfo.environment["NT_STYLES_UNLOCKED"] == "1" { status = .unlocked; return }
        #endif
        // Builds that sell nothing never touch the Keychain.
        guard shop != nil, let record = vault.read() else { return }
        status = record.inactive ? .inactive : .unlocked
    }

    var isUnlocked: Bool { status == .unlocked }
    /// False in builds without a shop: styles can be looked at, and nothing asks for money.
    var isForSale: Bool { shop != nil }
    var canRemove: Bool { isUnlocked && isForSale }

    /// A key opens every style, and people's own.
    func owns(_ styleID: String, isCustom: Bool) -> Bool { isUnlocked }

    func openCheckout() {
        if let shop { NSWorkspace.shared.open(shop.checkout) }
    }

    func clearFailure() { failure = nil }

    @discardableResult
    func unlock(key raw: String) async -> Bool {
        let key = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let shop, !isWorking else { return false }
        guard !key.isEmpty else { failure = .wrongKey; return false }
        isWorking = true
        failure = nil
        defer { isWorking = false }
        let client = PolarClient(shop: shop, send: send)
        switch await client.activate(key: key) {
        case .activated(let id):
            let old = vault.read()
            guard vault.write(Record(key: key, activationID: id)) else {
                _ = await client.deactivate(key: key, activationID: id)
                failure = .notSaved
                return false
            }
            // Entering a key again must not use up a second Mac.
            if let old, !old.activationID.isEmpty { _ = await client.deactivate(key: old.key, activationID: old.activationID) }
            status = .unlocked
            return true
        case .failed(let reason):
            failure = reason
            return false
        }
    }

    /// Quiet check at launch. Only a clear "this key no longer exists" locks; every other answer changes nothing.
    func refresh() async {
        guard let shop, var record = vault.read() else { return }
        let answer = await PolarClient(shop: shop, send: send).validate(key: record.key, activationID: record.activationID)
        guard answer != .unknown, vault.read() == record, !isWorking else { return }
        let gone = answer == .gone
        if record.inactive != gone {
            record.inactive = gone
            _ = vault.write(record)
        }
        status = gone ? .inactive : .unlocked
    }

    /// Frees this Mac's place. Stays unlocked when Polar can't be reached, or the place would be lost.
    func removeFromThisMac() async {
        guard let shop, let record = vault.read(), !isWorking else { return }
        isWorking = true
        failure = nil
        defer { isWorking = false }
        guard await PolarClient(shop: shop, send: send).deactivate(key: record.key, activationID: record.activationID) else {
            failure = .notRemoved
            return
        }
        vault.erase()
        status = .locked
    }
}

/// Where styles are sold. Written into Info.plist by `scripts/release.sh`; the IDs are public, there is no secret.
struct StylesShop: Equatable {
    let organizationID: String
    let benefitID: String
    let checkout: URL
    var api = URL(string: "https://api.polar.sh")

    static var bundled: StylesShop? { StylesShop(info: Bundle.main.infoDictionary ?? [:]) }

    init?(info: [String: Any]) {
        guard let organization = info["NTPolarOrganizationID"] as? String, UUID(uuidString: organization) != nil,
              let benefit = info["NTPolarBenefitID"] as? String, UUID(uuidString: benefit) != nil,
              let link = info["NTPolarCheckoutURL"] as? String, let checkout = URL(string: link), checkout.scheme == "https" else { return nil }
        organizationID = organization
        benefitID = benefit
        self.checkout = checkout
        if info["NTPolarSandbox"] as? Bool == true { api = URL(string: "https://sandbox-api.polar.sh") }
    }
}
#endif
