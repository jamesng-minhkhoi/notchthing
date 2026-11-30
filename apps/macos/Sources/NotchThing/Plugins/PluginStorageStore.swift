import Foundation
import Observation

public struct PluginLogEntry: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let timestamp: Date
    public let pluginId: String
    public let level: String
    public let message: String

    public init(id: UUID = UUID(), timestamp: Date = Date(), pluginId: String, level: String = "info", message: String) {
        self.id = id
        self.timestamp = timestamp
        self.pluginId = pluginId
        self.level = level
        self.message = message
    }
}

/// Single-Responsibility store for sandboxed per-plugin persistent KV storage and user preferences.
@Observable
public final class PluginStorageStore {
    private let baseDirectory: URL?
    private let secretStore: any SecretStore
    private var kvCache: [String: [String: AnyCodableValue]] = [:]
    private var prefsCache: [String: [String: AnyCodableValue]] = [:]

    public init(baseDirectory: URL? = nil, secretStore: (any SecretStore)? = nil) {
        self.baseDirectory = baseDirectory
        self.secretStore = secretStore ?? (baseDirectory == nil ? InMemorySecretStore() : SystemKeychainSecretStore())
    }

    public func getValue(pluginId: String, key: String) -> AnyCodableValue? {
        ensureLoadedKV(pluginId: pluginId)
        return kvCache[pluginId]?[key]
    }

    public func setValue(pluginId: String, key: String, value: AnyCodableValue) {
        ensureLoadedKV(pluginId: pluginId)
        var dict = kvCache[pluginId] ?? [:]
        dict[key] = value
        kvCache[pluginId] = dict
        persist(dict, pluginId: pluginId, folder: "PluginData")
    }

    public func deleteValue(pluginId: String, key: String) {
        ensureLoadedKV(pluginId: pluginId)
        kvCache[pluginId]?.removeValue(forKey: key)
        persist(kvCache[pluginId] ?? [:], pluginId: pluginId, folder: "PluginData")
    }

    public func allPreferences(pluginId: String, specs: [PluginPreferenceSpec]) -> [String: AnyCodableValue] {
        ensureLoadedPrefs(pluginId: pluginId)
        var resolved = prefsCache[pluginId] ?? [:]
        for spec in specs {
            if spec.type == "secret" {
                if let secret = secretStore.readSecret(pluginId: pluginId, key: spec.key) {
                    resolved[spec.key] = .string(secret)
                } else if let def = spec.defaultValue {
                    resolved[spec.key] = def
                }
            } else if resolved[spec.key] == nil, let def = spec.defaultValue {
                resolved[spec.key] = def
            }
        }
        return resolved
    }

    public func setPreference(pluginId: String, key: String, value: AnyCodableValue, isSecret: Bool = false) {
        if isSecret {
            if case .string(let secretVal) = value, !secretVal.isEmpty {
                secretStore.writeSecret(pluginId: pluginId, key: key, value: secretVal)
            } else {
                secretStore.deleteSecret(pluginId: pluginId, key: key)
            }
            return
        }
        ensureLoadedPrefs(pluginId: pluginId)
        var dict = prefsCache[pluginId] ?? [:]
        dict[key] = value
        prefsCache[pluginId] = dict
        persist(dict, pluginId: pluginId, folder: "PluginPrefs")
    }

    private func ensureLoadedKV(pluginId: String) {
        guard kvCache[pluginId] == nil else { return }
        kvCache[pluginId] = load(pluginId: pluginId, folder: "PluginData")
    }

    private func ensureLoadedPrefs(pluginId: String) {
        guard prefsCache[pluginId] == nil else { return }
        prefsCache[pluginId] = load(pluginId: pluginId, folder: "PluginPrefs")
    }

    private func fileURL(pluginId: String, folder: String) -> URL? {
        guard let base = baseDirectory else { return nil }
        let safeId = pluginId.replacingOccurrences(of: "/", with: "_")
        return base.appendingPathComponent(folder).appendingPathComponent("\(safeId).json")
    }

    private func load(pluginId: String, folder: String) -> [String: AnyCodableValue] {
        guard let url = fileURL(pluginId: pluginId, folder: folder),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: AnyCodableValue].self, from: data) else {
            return [:]
        }
        return decoded
    }

    private func persist(_ dict: [String: AnyCodableValue], pluginId: String, folder: String) {
        guard let url = fileURL(pluginId: pluginId, folder: folder),
              let data = try? JSONEncoder().encode(dict) else { return }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: url, options: .atomic)
    }
}
