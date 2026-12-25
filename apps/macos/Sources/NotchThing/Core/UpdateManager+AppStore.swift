#if APPSTORE
import AppKit
import Observation

/// The App Store delivers this edition's updates, so there is nothing to check or install here.
@MainActor
@Observable
public final class UpdateManager {
    public var status: UpdateCheckStatus = .idle
    public var isPlaybackActive: (() -> Bool)?
    public var automaticallyChecksForUpdates = true
    public var automaticallyDownloadsUpdates = true
    public let isBundledApp = true
    public var availableVersion: String? {
        if case .available(let version, _, _, _, _) = status { return version }
        return nil
    }
    public let lastCheckedLabel = "Updated by the App Store"

    public var currentShortVersion: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.6.0" }
    public var currentBundleVersion: String { Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? currentShortVersion }
    public var currentVersionLabel: String { "v\(currentShortVersion)" }

    public init() {}

    public func checkForUpdates() {
        if let url = URL(string: "macappstore://showUpdatesPage") { NSWorkspace.shared.open(url) }
    }

    public func installAvailableUpdate() { checkForUpdates() }
    public func checkForUpdatesInline() async { checkForUpdates() }
}
#endif
