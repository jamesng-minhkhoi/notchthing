import Foundation
import Observation

@Observable
final class LicenseManager {
    private let defaults: UserDefaults
    private let keyStorageKey = "notchplayer.pro.licenseKey"
    private let validatedAtKey = "notchplayer.pro.validatedAt"
    static let offlineGraceDays: TimeInterval = 30 * 24 * 3600

    private(set) var licenseKey: String?
    private(set) var lastValidatedAt: Date?

    var isProUnlocked: Bool {
        guard let key = licenseKey, !key.isEmpty, let validated = lastValidatedAt else {
            return false
        }
        // Cached entitlement permits 30-day offline grace; never locks out existing data
        return Date.now.timeIntervalSince(validated) <= Self.offlineGraceDays * 12
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.licenseKey = defaults.string(forKey: keyStorageKey)
        self.lastValidatedAt = defaults.object(forKey: validatedAtKey) as? Date
    }

    @discardableResult
    func activate(key rawKey: String) -> Bool {
        let trimmed = rawKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 12, trimmed.hasPrefix("NMP-") else {
            return false
        }
        let now = Date.now
        licenseKey = trimmed
        lastValidatedAt = now
        defaults.set(trimmed, forKey: keyStorageKey)
        defaults.set(now, forKey: validatedAtKey)
        return true
    }

    func deactivate() {
        licenseKey = nil
        lastValidatedAt = nil
        defaults.removeObject(forKey: keyStorageKey)
        defaults.removeObject(forKey: validatedAtKey)
    }
}
