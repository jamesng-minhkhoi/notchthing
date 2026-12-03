import AppKit
import Foundation
import Observation
import Sparkle

public enum UpdateCheckStatus: Equatable {
    case idle
    case checking
    case upToDate
    case available(version: String, notes: [String], sizeLabel: String?)
    case error(String)
}

/// Wraps Sparkle 2 (`SPUStandardUpdaterController`) for 1-click EdDSA-verified auto-updates
/// plus inline appcast inspection so Settings can render live version status & release notes.
@MainActor
@Observable
public final class UpdateManager {
    private static let defaultFeedURL = "https://raw.githubusercontent.com/jamesng-minhkhoi/notchthing/main/apps/web/public/appcast.xml"
    private static let releasesURL = URL(string: "https://github.com/jamesng-minhkhoi/notchthing/releases/latest")

    private var controller: SPUStandardUpdaterController?
    public var status: UpdateCheckStatus = .idle
    public var lastCheckedDate: Date?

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
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.4.2"
    }

    public var currentVersionLabel: String {
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? currentShortVersion
        return build == currentShortVersion ? "v\(currentShortVersion)" : "v\(currentShortVersion) (\(build))"
    }

    public var availableVersion: String? {
        if case .available(let version, _, _) = status { return version }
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
            let ctrl = SPUStandardUpdaterController(
                startingUpdater: true,
                updaterDelegate: nil,
                userDriverDelegate: nil
            )
            ctrl.updater.automaticallyChecksForUpdates = autoCheck
            ctrl.updater.automaticallyDownloadsUpdates = autoDownload
            ctrl.updater.updateCheckInterval = 86_400
            self.controller = ctrl
            self.lastCheckedDate = ctrl.updater.lastUpdateCheckDate
        }
    }

    /// Triggers Sparkle's native signed download & install flow (or opens Releases when unbundled).
    public func checkForUpdates() {
        if let controller {
            controller.checkForUpdates(nil)
        } else if let url = Self.releasesURL {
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
            if let parsed = Self.parseLatestAppcastItem(xml),
               Self.isVersion(parsed.version, newerThan: currentShortVersion) {
                status = .available(version: parsed.version, notes: parsed.notes, sizeLabel: parsed.sizeLabel)
            } else {
                status = .upToDate
            }
        } catch {
            status = .error("Unable to check for updates right now.")
        }
    }

    private struct ParsedItem {
        let version: String
        let notes: [String]
        let sizeLabel: String?
    }

    private static func parseLatestAppcastItem(_ xml: String) -> ParsedItem? {
        guard let itemRange = xml.range(of: "<item>[\\s\\S]*?</item>", options: .regularExpression) else { return nil }
        let item = String(xml[itemRange])

        let version = firstCapture(in: item, pattern: #"sparkle:shortVersionString\s*=\s*"([^"]+)""#)
            ?? firstCapture(in: item, pattern: #"<sparkle:shortVersionString>([^<]+)</sparkle:shortVersionString>"#)
            ?? firstCapture(in: item, pattern: #"<title>[^0-9]*([0-9]+\.[0-9]+(?:\.[0-9]+)?)</title>"#)
        guard let version else { return nil }

        var sizeLabel: String?
        if let bytesStr = firstCapture(in: item, pattern: #"length\s*=\s*"([0-9]+)""#),
           let bytes = Double(bytesStr), bytes > 0 {
            sizeLabel = String(format: "%.1f MB", bytes / 1_048_576.0)
        }

        var notes: [String] = []
        if let desc = firstCapture(in: item, pattern: #"<description>(?:<!\[CDATA\[)?([\s\S]*?)(?:\]\]>)?</description>"#) {
            let liMatches = allCaptures(in: desc, pattern: #"<li[^>]*>([\s\S]*?)</li>"#)
            if !liMatches.isEmpty {
                notes = liMatches.map { stripHTML($0) }.filter { !$0.isEmpty }
            } else {
                let plain = stripHTML(desc)
                if !plain.isEmpty { notes = [plain] }
            }
        }
        return ParsedItem(version: version.trimmingCharacters(in: .whitespacesAndNewlines), notes: notes, sizeLabel: sizeLabel)
    }

    private static func stripHTML(_ raw: String) -> String {
        raw.replacingOccurrences(of: #"<[^>]+>"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func firstCapture(in text: String, pattern: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              match.numberOfRanges > 1,
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[range])
    }

    private static func allCaptures(in text: String, pattern: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { match in
            guard match.numberOfRanges > 1, let range = Range(match.range(at: 1), in: text) else { return nil }
            return String(text[range])
        }
    }

    static func isVersion(_ lhs: String, newerThan rhs: String) -> Bool {
        let a = lhs.split(separator: ".").compactMap { Int($0) }
        let b = rhs.split(separator: ".").compactMap { Int($0) }
        let count = max(a.count, b.count)
        for idx in 0..<count {
            let av = idx < a.count ? a[idx] : 0
            let bv = idx < b.count ? b[idx] : 0
            if av != bv { return av > bv }
        }
        return false
    }
}
