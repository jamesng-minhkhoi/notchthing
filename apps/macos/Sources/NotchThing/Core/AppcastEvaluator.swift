#if !APPSTORE
import Foundation
import Sparkle

enum AppcastEvaluator {
    struct ParsedItem {
        let shortVersion: String
        let bundleVersion: String
        let minimumSystemVersion: String?
        let notes: [String]
        let sizeLabel: String?
    }

    static func evaluate(
        _ xml: String,
        currentShortVersion: String,
        currentBundleVersion: String,
        isBundledApp: Bool,
        osVersion: OperatingSystemVersion = ProcessInfo.processInfo.operatingSystemVersion
    ) -> UpdateCheckStatus {
        let compatible = parseItems(xml).filter { item in
            item.minimumSystemVersion.map { meetsMinimumOS($0, current: osVersion) } ?? true
        }
        guard let best = compatible.max(by: compareItems) else { return .upToDate }

        let isNewerShort = isVersion(best.shortVersion, newerThan: currentShortVersion)
        let sparkleOrdersNewer = SUStandardVersionComparator.default.compareVersion(
            currentBundleVersion,
            toVersion: best.bundleVersion
        ) == .orderedAscending
        let isSameShortNewerBuild = isBundledApp && best.shortVersion == currentShortVersion && sparkleOrdersNewer

        guard isNewerShort || isSameShortNewerBuild else { return .upToDate }
        return .available(
            version: best.shortVersion,
            notes: best.notes,
            sizeLabel: best.sizeLabel,
            canSparkleInstall: isBundledApp && sparkleOrdersNewer,
            releaseURL: releaseURL(for: best.shortVersion)
        )
    }

    static func parseItems(_ xml: String) -> [ParsedItem] {
        allCaptures(in: xml, pattern: #"(<item>[\s\S]*?</item>)"#).compactMap { parseItem($0) }
    }

    private static func parseItem(_ item: String) -> ParsedItem? {
        let shortVersion = firstCapture(in: item, pattern: #"sparkle:shortVersionString\s*=\s*"([^"]+)""#)
            ?? firstCapture(in: item, pattern: #"<sparkle:shortVersionString>([^<]+)</sparkle:shortVersionString>"#)
            ?? firstCapture(in: item, pattern: #"<title>[^0-9]*([0-9]+\.[0-9]+(?:\.[0-9]+)?)</title>"#)
        guard let rawShort = shortVersion?.trimmingCharacters(in: .whitespacesAndNewlines),
              !rawShort.isEmpty else { return nil }

        let rawBundle = firstCapture(in: item, pattern: #"sparkle:version\s*=\s*"([^"]+)""#)
            ?? firstCapture(in: item, pattern: #"<sparkle:version>([^<]+)</sparkle:version>"#)
        let bundleVersion = rawBundle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? rawShort
        let minOS = firstCapture(in: item, pattern: #"<sparkle:minimumSystemVersion>([^<]+)</sparkle:minimumSystemVersion>"#)?
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let bytes = firstCapture(in: item, pattern: #"length\s*=\s*"([0-9]+)""#).flatMap(Double.init) ?? 0
        let desc = firstCapture(in: item, pattern: #"<description>(?:<!\[CDATA\[)?([\s\S]*?)(?:\]\]>)?</description>"#)

        return ParsedItem(
            shortVersion: rawShort,
            bundleVersion: bundleVersion,
            minimumSystemVersion: minOS,
            notes: parseNotes(fromDescription: desc),
            sizeLabel: formatSize(bytes: bytes)
        )
    }

    private static func compareItems(_ lhs: ParsedItem, _ rhs: ParsedItem) -> Bool {
        if lhs.shortVersion != rhs.shortVersion {
            return isVersion(rhs.shortVersion, newerThan: lhs.shortVersion)
        }
        return SUStandardVersionComparator.default.compareVersion(
            lhs.bundleVersion,
            toVersion: rhs.bundleVersion
        ) == .orderedAscending
    }

    static func releaseURL(for version: String) -> URL? {
        URL(string: "https://github.com/jamesng-minhkhoi/notchthing/releases/tag/v\(version)")
            ?? UpdateManager.releasesURL
    }

    static func formatSize(bytes: Double) -> String? {
        bytes > 0 ? String(format: "%.1f MB", bytes / 1_048_576.0) : nil
    }

    static func parseNotes(fromDescription desc: String?) -> [String] {
        guard let desc else { return [] }
        let liMatches = allCaptures(in: desc, pattern: #"<li[^>]*>([\s\S]*?)</li>"#)
        if !liMatches.isEmpty {
            return liMatches.map(stripHTML).filter { !$0.isEmpty }
        }
        let plain = stripHTML(desc)
        return plain.isEmpty ? [] : [plain]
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

    private static func meetsMinimumOS(_ minVersion: String, current: OperatingSystemVersion) -> Bool {
        let parts = minVersion.split(separator: ".").compactMap { Int($0) }
        let minOS = OperatingSystemVersion(
            majorVersion: parts.first ?? 0,
            minorVersion: parts.count > 1 ? parts[1] : 0,
            patchVersion: parts.count > 2 ? parts[2] : 0
        )
        let curTuple = (current.majorVersion, current.minorVersion, current.patchVersion)
        let minTuple = (minOS.majorVersion, minOS.minorVersion, minOS.patchVersion)
        return curTuple >= minTuple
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
}
#endif
