import Foundation
import Observation
import Sparkle

/// Wraps Sparkle 2 (`SPUStandardUpdaterController`) for 1-click EdDSA-verified auto-updates.
/// Safely no-ops when launched via `swift run` outside an `.app` bundle.
@Observable
public final class UpdateManager {
    private var controller: SPUStandardUpdaterController?
    public var automaticallyChecksForUpdates: Bool {
        didSet {
            UserDefaults.standard.set(automaticallyChecksForUpdates, forKey: "nt.autoCheckUpdates")
            controller?.updater.automaticallyChecksForUpdates = automaticallyChecksForUpdates
        }
    }

    public var isBundledApp: Bool {
        Bundle.main.bundleURL.pathExtension == "app"
    }

    public var currentVersionLabel: String {
        let ver = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "v\(ver) (\(build))"
    }

    public var canCheckForUpdates: Bool {
        controller?.updater.canCheckForUpdates ?? false
    }

    public init() {
        let autoCheck = UserDefaults.standard.object(forKey: "nt.autoCheckUpdates") as? Bool ?? true
        self.automaticallyChecksForUpdates = autoCheck

        // Only start Sparkle when running inside a packaged `.app` bundle (avoids alerts in `swift run` / `swift test`).
        if Bundle.main.bundleURL.pathExtension == "app" {
            let ctrl = SPUStandardUpdaterController(
                startingUpdater: true,
                updaterDelegate: nil,
                userDriverDelegate: nil
            )
            ctrl.updater.automaticallyChecksForUpdates = autoCheck
            ctrl.updater.updateCheckInterval = 86_400 // 24 hours
            self.controller = ctrl
        }
    }

    public func checkForUpdates() {
        controller?.checkForUpdates(nil)
    }
}
