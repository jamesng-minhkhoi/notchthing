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
    private static let maxStorageBytes = 1_048_576
    private let baseDirectory: URL?
    private let secretStore: any SecretStore
    private var kvCache: [String: [String: AnyCodableValue]] = [:]
    private var prefsCache: [String: [String: AnyCodableValue]] = [:]
    private var secretCache: [String: String] = [:]
    private var fetchedSecretKeys: Set<String> = []

    public init(baseDirectory: URL? = nil, secretStore: (any SecretStore)? = nil) {
        self.baseDirectory = baseDirectory
        self.secretStore = secretStore ?? (baseDirectory == nil ? InMemorySecretStore() : SystemKeychainSecretStore())
    }

    public func getValue(pluginId: String, key: String) -> AnyCodableValue? {
        guard Self.isSafePluginId(pluginId) else { return nil }
        ensureLoadedKV(pluginId: pluginId)
        return kvCache[pluginId]?[key]
    }

    public func setValue(pluginId: String, key: String, value: AnyCodableValue) {
        guard Self.isSafePluginId(pluginId) else { return }
        ensureLoadedKV(pluginId: pluginId)
        var dict = kvCache[pluginId] ?? [:]
        dict[key] = value
        guard persist(dict, pluginId: pluginId, folder: "PluginData") else { return }
        kvCache[pluginId] = dict
    }

    public func deleteValue(pluginId: String, key: String) {
        guard Self.isSafePluginId(pluginId) else { return }
        ensureLoadedKV(pluginId: pluginId)
        var dict = kvCache[pluginId] ?? [:]
        dict.removeValue(forKey: key)
        guard persist(dict, pluginId: pluginId, folder: "PluginData") else { return }
        kvCache[pluginId] = dict
    }

    public func allPreferences(pluginId: String, specs: [PluginPreferenceSpec]) -> [String: AnyCodableValue] {
        guard Self.isSafePluginId(pluginId) else { return [:] }
        ensureLoadedPrefs(pluginId: pluginId)
        var resolved = prefsCache[pluginId] ?? [:]
        for spec in specs {
            if spec.type == "secret" {
                let cacheKey = Self.secretCacheKey(pluginId: pluginId, key: spec.key)
                if !fetchedSecretKeys.contains(cacheKey) {
                    fetchedSecretKeys.insert(cacheKey)
                    if let secret = secretStore.readSecret(pluginId: pluginId, key: spec.key) {
                        secretCache[cacheKey] = secret
                    }
                }
                if let cached = secretCache[cacheKey], !cached.isEmpty {
                    resolved[spec.key] = .string(cached)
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
        guard Self.isSafePluginId(pluginId) else { return }
        if isSecret {
            let cacheKey = Self.secretCacheKey(pluginId: pluginId, key: key)
            fetchedSecretKeys.insert(cacheKey)
            if case .string(let secretVal) = value, !secretVal.isEmpty {
                secretStore.writeSecret(pluginId: pluginId, key: key, value: secretVal)
                secretCache[cacheKey] = secretVal
            } else {
                secretStore.deleteSecret(pluginId: pluginId, key: key)
                secretCache.removeValue(forKey: cacheKey)
            }
            return
        }
        ensureLoadedPrefs(pluginId: pluginId)
        var dict = prefsCache[pluginId] ?? [:]
        dict[key] = value
        guard persist(dict, pluginId: pluginId, folder: "PluginPrefs") else { return }
        prefsCache[pluginId] = dict
    }

    public func clearPlugin(pluginId: String) {
        kvCache.removeValue(forKey: pluginId)
        prefsCache.removeValue(forKey: pluginId)
        let prefix = "\(pluginId)\u{0}"
        for key in secretCache.keys where key.hasPrefix(prefix) {
            secretCache.removeValue(forKey: key)
        }
        fetchedSecretKeys = fetchedSecretKeys.filter { !$0.hasPrefix(prefix) }
    }

    private func ensureLoadedKV(pluginId: String) {
        guard kvCache[pluginId] == nil else { return }
        kvCache[pluginId] = load(pluginId: pluginId, folder: "PluginData")
    }

    private func ensureLoadedPrefs(pluginId: String) {
        guard prefsCache[pluginId] == nil else { return }
        prefsCache[pluginId] = load(pluginId: pluginId, folder: "PluginPrefs")
    }

    private static func secretCacheKey(pluginId: String, key: String) -> String {
        "\(pluginId)\u{0}\(key)"
    }

    private static func isSafePluginId(_ pluginId: String) -> Bool {
        !pluginId.isEmpty && !pluginId.contains("/") && !pluginId.contains("..") && !pluginId.contains("\\")
    }

    private func fileURL(pluginId: String, folder: String) -> URL? {
        guard Self.isSafePluginId(pluginId), let base = baseDirectory else { return nil }
        let folderURL = base.appendingPathComponent(folder)
        let targetURL = folderURL.appendingPathComponent("\(pluginId).json")
        let folderPath = folderURL.standardizedFileURL.path
        let prefix = folderPath.hasSuffix("/") ? folderPath : folderPath + "/"
        guard targetURL.standardizedFileURL.path.hasPrefix(prefix) else { return nil }
        return targetURL
    }

    private func load(pluginId: String, folder: String) -> [String: AnyCodableValue] {
        guard let url = fileURL(pluginId: pluginId, folder: folder),
              let data = try? Data(contentsOf: url),
              data.count <= Self.maxStorageBytes,
              let decoded = try? JSONDecoder().decode([String: AnyCodableValue].self, from: data) else {
            return [:]
        }
        return decoded
    }

    private func persist(_ dict: [String: AnyCodableValue], pluginId: String, folder: String) -> Bool {
        guard let data = try? JSONEncoder().encode(dict),
              data.count <= Self.maxStorageBytes else {
            return false
        }
        guard let url = fileURL(pluginId: pluginId, folder: folder) else { return true }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        do {
            try data.write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }
}
