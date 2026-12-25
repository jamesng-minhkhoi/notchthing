import Foundation

extension UserDefaults {
    /// Settings kept in the temporary folder, so tests leave nothing in ~/Library/Preferences.
    static func temporary() -> UserDefaults {
        UserDefaults(suiteName: FileManager.default.temporaryDirectory.appendingPathComponent("nt-\(UUID().uuidString)").path) ?? .standard
    }
}
@testable import NotchThing

#if !APPSTORE
final class MemoryVault: StylesVault {
    var record: StylesLicense.Record?
    var accepts = true
    init(_ record: StylesLicense.Record? = nil) { self.record = record }
    func read() -> StylesLicense.Record? { record }
    func write(_ record: StylesLicense.Record) -> Bool { if accepts { self.record = record }; return accepts }
    func erase() { record = nil }
}

/// Stands in for Polar: answers each call from a script and remembers what was asked.
final class FakePolar {
    static let info: [String: Any] = [
        "NTPolarOrganizationID": "00000000-0000-4000-8000-000000000001",
        "NTPolarBenefitID": "00000000-0000-4000-8000-000000000002",
        "NTPolarCheckoutURL": "https://example.com/checkout"
    ]
    static let missing = #"{"error":"ResourceNotFound","detail":"Not found"}"#
    static let refused = #"{"error":"NotPermitted","detail":"No"}"#
    static func activated(benefit: String = "00000000-0000-4000-8000-000000000002") -> String {
        #"{"id":"act-1","license_key":{"id":"k","status":"granted","benefit_id":"\#(benefit)","limit_activations":3}}"#
    }

    var answers: [String: (Int, String)] = [:]
    var offline = false
    private(set) var calls: [String] = []
    private(set) var bodies: [[String: String]] = []

    func send(_ request: URLRequest) async throws -> (Data, Int) {
        let call = request.url?.lastPathComponent ?? ""
        calls.append(call)
        bodies.append((try? JSONDecoder().decode([String: String].self, from: request.httpBody ?? Data())) ?? [:])
        if offline { throw URLError(.notConnectedToInternet) }
        let (code, body) = answers[call] ?? (500, "")
        return (Data(body.utf8), code)
    }
}

extension StylesLicense {
    static func stub(_ polar: FakePolar = FakePolar(), vault: MemoryVault = MemoryVault()) -> StylesLicense {
        StylesLicense(shop: StylesShop(info: FakePolar.info), vault: vault, send: polar.send)
    }
    static var testUnlocked: StylesLicense { stub(vault: MemoryVault(Record(key: "k", activationID: "a"))) }
}
#endif
