import Foundation
import Security

/// Dependency-Inverted secret storage contract for plugin `type: "secret"` preferences.
public protocol SecretStore: Sendable {
    func readSecret(pluginId: String, key: String) -> String?
    func writeSecret(pluginId: String, key: String, value: String)
    func deleteSecret(pluginId: String, key: String)
}

/// Production macOS Keychain backend scoped per plugin (`com.notchthing.plugin.<id>`).
public struct SystemKeychainSecretStore: SecretStore {
    public init() {}

    public func readSecret(pluginId: String, key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName(for: pluginId),
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    public func writeSecret(pluginId: String, key: String, value: String) {
        guard let data = value.data(using: .utf8) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName(for: pluginId),
            kSecAttrAccount as String: key
        ]
        let attributes: [String: Any] = [kSecValueData as String: data]
        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecItemNotFound {
            var addQuery = query
            addQuery[kSecValueData as String] = data
            SecItemAdd(addQuery as CFDictionary, nil)
        }
    }

    public func deleteSecret(pluginId: String, key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName(for: pluginId),
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
    }

    private func serviceName(for pluginId: String) -> String {
        "com.notchthing.plugin.\(pluginId)"
    }
}

/// Thread-safe in-memory secret store for deterministic unit tests (zero Keychain UI prompts).
public final class InMemorySecretStore: SecretStore, @unchecked Sendable {
    private let lock = NSLock()
    private nonisolated(unsafe) var items: [String: String] = [:]

    public nonisolated init() {}

    public nonisolated func readSecret(pluginId: String, key: String) -> String? {
        lock.lock()
        defer { lock.unlock() }
        return items["\(pluginId)::\(key)"]
    }

    public nonisolated func writeSecret(pluginId: String, key: String, value: String) {
        lock.lock()
        items["\(pluginId)::\(key)"] = value
        lock.unlock()
    }

    public nonisolated func deleteSecret(pluginId: String, key: String) {
        lock.lock()
        items.removeValue(forKey: "\(pluginId)::\(key)")
        lock.unlock()
    }
}
