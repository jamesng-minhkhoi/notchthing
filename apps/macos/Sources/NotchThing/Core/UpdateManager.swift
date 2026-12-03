import AppKit
import Foundation
import Observation
import Sparkle

public enum UpdateCheckStatus: Equatable {
    case idle
    case checking
    case upToDate
    case available(
        version: String,
        notes: [String],
        sizeLabel: String?,
        canSparkleInstall: Bool,
        releaseURL: URL?
    )
    case error(String)
}

/// Wraps Sparkle 2 (`SPUStandardUpdaterController`) for 1-click EdDSA-verified auto-updates
/// plus inline appcast inspection so Settings stays aligned with Sparkle's bundle comparison.
@MainActor
@Observable
public final class UpdateManager {
    private static let defaultFeedURL =
        "https://raw.githubusercontent.com/jamesng-minhkhoi/notchthing/main/apps/web/public/appcast.xml"
    static let releasesURL = URL(string: "https://github.com/jamesng-minhkhoi/notchthing/releases/latest")

    private var controller: SPUStandardUpdaterController?
    private var delegateProxy: UpdaterDelegateProxy?
    public var status: UpdateCheckStatus = .idle
    public var lastCheckedDate: Date?
    public var isPlaybackActive: (() -> Bool)?
    private var pendingInstallHandler: (() -> Void)?
    private var postponePollTask: Task<Void, Never>?

    public var automaticallyChecksForUpdates: Bool {
        didSet {
            UserDefaults.standard.set(automaticallyChecksForUpdates, forKey: "nt.autoCheckUpdates")
            controller?.updater.automaticallyChecksForUpdates = automaticallyChecksForUpdates
        }
    }

    public var automaticallyDownloadsUpdates: Bool {
        didSet {
            UserDefaults.standard.set(automaticallyDownloadsUpdates, forKey: "nt.autoDownloadUpdates")
            controller?.updater.automaticallyDownloadsUpdates = automaticallyDownloadsUpdates
        }
    }

    public var isBundledApp: Bool {
        Bundle.main.bundleURL.pathExtension == "app"
    }

    public var currentShortVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.4.5"
    }

    public var currentBundleVersion: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? currentShortVersion
    }

    public var currentVersionLabel: String {
        currentBundleVersion == currentShortVersion
            ? "v\(currentShortVersion)"
            : "v\(currentShortVersion) (\(currentBundleVersion))"
    }

    public var availableVersion: String? {
        if case .available(let version, _, _, _, _) = status { return version }
        return nil
    }

    public var canCheckForUpdates: Bool {
        controller?.updater.canCheckForUpdates ?? true
    }

    public var lastCheckedLabel: String {
        guard let date = lastCheckedDate ?? controller?.updater.lastUpdateCheckDate else {
            return "Not checked yet"
        }
        let fmt = RelativeDateTimeFormatter()
        fmt.unitsStyle = .short
        return "Checked \(fmt.localizedString(for: date, relativeTo: Date()))"
    }

    public init() {
        let autoCheck = UserDefaults.standard.object(forKey: "nt.autoCheckUpdates") as? Bool ?? true
        let autoDownload = UserDefaults.standard.object(forKey: "nt.autoDownloadUpdates") as? Bool ?? true
        self.automaticallyChecksForUpdates = autoCheck
        self.automaticallyDownloadsUpdates = autoDownload

        if Bundle.main.bundleURL.pathExtension == "app" {
            let proxy = UpdaterDelegateProxy()
            let ctrl = SPUStandardUpdaterController(
                startingUpdater: true,
                updaterDelegate: proxy,
                userDriverDelegate: nil
            )
            proxy.owner = self
            ctrl.updater.automaticallyChecksForUpdates = autoCheck
            ctrl.updater.automaticallyDownloadsUpdates = autoDownload
            ctrl.updater.updateCheckInterval = 86_400
            self.delegateProxy = proxy
            self.controller = ctrl
            self.lastCheckedDate = ctrl.updater.lastUpdateCheckDate
        }
    }

    /// Triggers Sparkle's native signed download & install flow, or opens Releases if Sparkle cannot upgrade this build.
    public func checkForUpdates() {
        if case .available(_, _, _, false, let releaseURL) = status,
           let url = releaseURL ?? Self.releasesURL {
            NSWorkspace.shared.open(url)
            return
        }
        if let controller {
            controller.checkForUpdates(nil)
        } else if let url = Self.releasesURL {
            NSWorkspace.shared.open(url)
        }
    }

    /// Executes the primary action for an already-discovered update in Settings.
    public func installAvailableUpdate() {
        guard case .available(_, _, _, let canSparkleInstall, let releaseURL) = status else {
            checkForUpdates()
            return
        }
        if canSparkleInstall, let controller {
            controller.checkForUpdates(nil)
        } else if let url = releaseURL ?? Self.releasesURL {
            NSWorkspace.shared.open(url)
        }
    }

    /// Checks the signed appcast feed inline to display version & release notes right inside Settings.
    public func checkForUpdatesInline() async {
        status = .checking
        let feedStr = (Bundle.main.infoDictionary?["SUFeedURL"] as? String) ?? Self.defaultFeedURL
        guard let url = URL(string: feedStr) else {
            status = .error("Invalid update feed URL.")
            return
        }

        do {
            var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
            request.setValue("NotchThing/\(currentShortVersion)", forHTTPHeaderField: "User-Agent")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
                  let xml = String(data: data, encoding: .utf8) else {
                status = .error("Could not reach the update server.")
                return
            }
            lastCheckedDate = Date()
            status = AppcastEvaluator.evaluate(
                xml,
                currentShortVersion: currentShortVersion,
                currentBundleVersion: currentBundleVersion,
                isBundledApp: isBundledApp
            )
        } catch {
            status = .error("Unable to check for updates right now.")
        }
    }

    fileprivate func handleSparkleFoundUpdate(_ item: SUAppcastItem) {
        lastCheckedDate = Date()
        let notes = AppcastEvaluator.parseNotes(fromDescription: item.itemDescription)
        let sizeLabel = AppcastEvaluator.formatSize(bytes: Double(item.contentLength))
        status = .available(
            version: item.displayVersionString,
            notes: notes,
            sizeLabel: sizeLabel,
            canSparkleInstall: isBundledApp,
            releaseURL: AppcastEvaluator.releaseURL(for: item.displayVersionString)
        )
    }

    fileprivate func handleSparkleNoUpdate(_ error: NSError) {
        lastCheckedDate = Date()
        let reason = error.userInfo[SPUNoUpdateFoundReasonKey] as? Int
        if reason == Int(SPUNoUpdateFoundReason.onNewerThanLatestVersion.rawValue),
           let item = error.userInfo[SPULatestAppcastItemFoundKey] as? SUAppcastItem,
           AppcastEvaluator.isVersion(item.displayVersionString, newerThan: currentShortVersion) {
            let notes = AppcastEvaluator.parseNotes(fromDescription: item.itemDescription)
            let sizeLabel = AppcastEvaluator.formatSize(bytes: Double(item.contentLength))
            status = .available(
                version: item.displayVersionString,
                notes: notes,
                sizeLabel: sizeLabel,
                canSparkleInstall: false,
                releaseURL: AppcastEvaluator.releaseURL(for: item.displayVersionString)
            )
            return
        }
        status = .upToDate
    }

    fileprivate func syncLastCheckedDate() {
        if let date = controller?.updater.lastUpdateCheckDate {
            lastCheckedDate = date
        }
    }

    static func isVersion(_ lhs: String, newerThan rhs: String) -> Bool {
        AppcastEvaluator.isVersion(lhs, newerThan: rhs)
    }

    func shouldPostponeRelaunch(installHandler: @escaping () -> Void) -> Bool {
        guard isPlaybackActive?() == true else { return false }
        pendingInstallHandler = installHandler
        postponePollTask?.cancel()
        postponePollTask = Task { @MainActor [weak self] in
            while let self, !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(500))
                guard !Task.isCancelled else { break }
                if self.isPlaybackActive?() != true {
                    let handler = self.pendingInstallHandler
                    self.pendingInstallHandler = nil
                    handler?()
                    break
                }
            }
        }
        return true
    }
}

nonisolated private final class SendableInstallBox: @unchecked Sendable {
    let invoke: () -> Void
    init(_ invoke: @escaping () -> Void) { self.invoke = invoke }
}

private final class UpdaterDelegateProxy: NSObject, SPUUpdaterDelegate {
    weak var owner: UpdateManager?

    func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        Task { @MainActor [weak owner] in
            owner?.handleSparkleFoundUpdate(item)
        }
    }

    func updaterDidNotFindUpdate(_ updater: SPUUpdater, error: Error) {
        let nsError = error as NSError
        Task { @MainActor [weak owner] in
            owner?.handleSparkleNoUpdate(nsError)
        }
    }

    func updater(_ updater: SPUUpdater, didFinishUpdateCycleFor updateCheck: SPUUpdateCheck, error: Error?) {
        Task { @MainActor [weak owner] in
            owner?.syncLastCheckedDate()
        }
    }

    nonisolated func updater(
        _ updater: SPUUpdater,
        shouldPostponeRelaunchForUpdate item: SUAppcastItem,
        untilInvokingBlock installHandler: @escaping () -> Void
    ) -> Bool {
        let box = SendableInstallBox(installHandler)
        if Thread.isMainThread {
            return MainActor.assumeIsolated {
                owner?.shouldPostponeRelaunch(installHandler: box.invoke) ?? false
            }
        }
        return DispatchQueue.main.sync {
            MainActor.assumeIsolated {
                owner?.shouldPostponeRelaunch(installHandler: box.invoke) ?? false
            }
        }
    }
}
