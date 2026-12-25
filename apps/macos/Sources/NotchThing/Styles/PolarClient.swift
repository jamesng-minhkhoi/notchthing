#if !APPSTORE
import Foundation
import Security

/// The three license calls Polar offers to apps. They need no secret, so nothing sensitive ships in the app.
struct PolarClient {
    typealias Send = (URLRequest) async throws -> (Data, Int)

    enum Activation: Equatable { case activated(String), failed(StylesLicense.Failure) }
    enum Validation: Equatable { case valid, gone, unknown }

    let shop: StylesShop
    let send: Send

    static let overNetwork: Send = { request in
        let (data, response) = try await URLSession.shared.data(for: request)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }

    func activate(key: String) async -> Activation {
        struct Reply: Decodable {
            struct Key: Decodable { let benefit_id: String }
            let id: String
            let license_key: Key
        }
        guard let (data, code) = await post("activate", ["key": key, "label": "Mac"]) else { return .failed(.offline) }
        switch code {
        case 200:
            guard let reply = try? JSONDecoder().decode(Reply.self, from: data) else { return .failed(.unavailable) }
            guard reply.license_key.benefit_id.lowercased() == shop.benefitID.lowercased() else {
                // A key for something else from the same shop. Give the place back.
                _ = await deactivate(key: key, activationID: reply.id)
                return .failed(.wrongKey)
            }
            return .activated(reply.id)
        case 404 where isMissing(data), 422:
            return .failed(.wrongKey)
        case 403:
            // Polar answers 403 both for "no places left" and for a key that was turned off.
            return switch await validate(key: key, activationID: nil) {
            case .valid: .failed(.tooManyMacs)
            case .gone: .failed(.inactive)
            case .unknown: .failed(.unavailable)
            }
        default:
            return .failed(.unavailable)
        }
    }

    func validate(key: String, activationID: String?) async -> Validation {
        var body = ["key": key, "benefit_id": shop.benefitID]
        body["activation_id"] = activationID
        guard let (data, code) = await post("validate", body) else { return .unknown }
        if code == 200, (try? JSONSerialization.jsonObject(with: data)) != nil { return .valid }
        return code == 404 && isMissing(data) ? .gone : .unknown
    }

    /// True when the place is free, including when it already was.
    func deactivate(key: String, activationID: String) async -> Bool {
        guard let (data, code) = await post("deactivate", ["key": key, "activation_id": activationID]) else { return false }
        return code == 204 || (code == 404 && isMissing(data))
    }

    /// Wi-Fi login pages and outages also answer 404; only Polar's own answer counts.
    private func isMissing(_ data: Data) -> Bool {
        struct Problem: Decodable { let error: String }
        return (try? JSONDecoder().decode(Problem.self, from: data))?.error == "ResourceNotFound"
    }

    private func post(_ call: String, _ fields: [String: String]) async -> (Data, Int)? {
        guard let url = shop.api?.appendingPathComponent("v1/customer-portal/license-keys/\(call)") else { return nil }
        var body = fields
        body["organization_id"] = shop.organizationID
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(body)
        return try? await send(request)
    }
}

protocol StylesVault {
    func read() -> StylesLicense.Record?
    func write(_ record: StylesLicense.Record) -> Bool
    func erase()
}

/// Its own Keychain item, out of reach of plugins (theirs live under `com.notchthing.plugin.*`).
struct KeychainStylesVault: StylesVault {
    private let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "com.notchthing.styles",
        kSecAttrAccount as String: "license"
    ]

    func read() -> StylesLicense.Record? {
        var item: AnyObject?
        let wanted = query.merging([kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]) { $1 }
        guard SecItemCopyMatching(wanted as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(StylesLicense.Record.self, from: data)
    }

    func write(_ record: StylesLicense.Record) -> Bool {
        guard let data = try? JSONEncoder().encode(record) else { return false }
        let status = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        guard status == errSecItemNotFound else { return status == errSecSuccess }
        return SecItemAdd(query.merging([kSecValueData as String: data]) { $1 } as CFDictionary, nil) == errSecSuccess
    }

    func erase() { SecItemDelete(query as CFDictionary) }
}
#endif
