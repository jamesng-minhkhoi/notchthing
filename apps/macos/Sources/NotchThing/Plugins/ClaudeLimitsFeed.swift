import Foundation

/// One usage window (5-hour, weekly) of a signed-in AI account. Times are epoch milliseconds, ready for JS `Date`.
public struct AccountUsageLimit: Codable, Equatable, Sendable {
    public let label: String
    public let percentUsed: Double
    public let resetsAt: Double?
    public let updatedAt: Double?

    public nonisolated init(label: String, percentUsed: Double, resetsAt: Double? = nil, updatedAt: Double? = nil) {
        self.label = label
        self.percentUsed = percentUsed
        self.resetsAt = resetsAt
        self.updatedAt = updatedAt
    }
}

/// Keeps Claude Code's limits current without any network call: a small script set as Claude Code's
/// `statusLine` saves the `rate_limits` it is handed, then runs the person's own status line if they had one.
/// Installed only when the person turns it on, and removed again when they turn it off.
public struct ClaudeLimitsFeed: Sendable {
    public enum FeedError: LocalizedError {
        case claudeNotFound, unreadableSettings

        public var errorDescription: String? {
            switch self {
            case .claudeNotFound: "Claude Code isn't set up on this Mac yet. Run it once, then turn on live limits."
            case .unreadableSettings: "NotchThing couldn't read Claude Code's settings.json, so nothing was changed."
            }
        }
    }

    private let settingsURL: URL
    private let folder: URL
    /// macOS won't run a file written by a sandboxed app directly, but `sh` can read it.
    private let runsThroughShell: Bool

    public nonisolated init(home: URL, supportRoot: URL, runsThroughShell: Bool = false) {
        self.runsThroughShell = runsThroughShell
        settingsURL = home.appendingPathComponent(".claude/settings.json")
        folder = supportRoot.appendingPathComponent("ClaudeLimits")
    }

    public nonisolated static var standard: ClaudeLimitsFeed {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        // Claude Code can't reach into the App Store edition's container, so there the files sit in the folder the person shared.
        let root = Edition.isAppStore ? URL.realHome.appendingPathComponent(".claude/notchthing") : support.appendingPathComponent("NotchThing")
        return ClaudeLimitsFeed(home: .realHome, supportRoot: root, runsThroughShell: Edition.isAppStore)
    }

    private nonisolated var scriptURL: URL { folder.appendingPathComponent("statusline.sh") }
    private nonisolated var previousURL: URL { folder.appendingPathComponent("previous.sh") }
    private nonisolated var limitsURL: URL { folder.appendingPathComponent("limits.json") }
    /// Quoted for the shell: the path has a space in it.
    nonisolated var command: String { (runsThroughShell ? "/bin/sh " : "") + "'" + scriptURL.path.replacingOccurrences(of: "'", with: "'\\''") + "'" }

    // MARK: Turning it on and off

    public nonisolated func install() throws {
        guard FileManager.default.fileExists(atPath: settingsURL.deletingLastPathComponent().path) else { throw FeedError.claudeNotFound }
        let (text, settings) = try readSettings()
        let current = settings["statusLine"] as? [String: Any]
        let currentCommand = current?["command"] as? String

        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Self.script.write(to: scriptURL, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: scriptURL.path)
        // Already ours, or the person wrapped it in a command of their own: saving that as "previous" would loop.
        if currentCommand?.contains(scriptURL.path) == true { return }

        var updated = settings
        if let current, let currentCommand {
            try currentCommand.write(to: previousURL, atomically: true, encoding: .utf8)
            updated["statusLine"] = current.merging(["command": command]) { _, new in new }
            try write(updated, edits: replacements(of: currentCommand, with: command, in: text))
        } else {
            try? FileManager.default.removeItem(at: previousURL)
            updated["statusLine"] = ["type": "command", "command": command]
            try write(updated, edits: inserted(into: text, isEmpty: settings.isEmpty))
        }
    }

    public nonisolated func uninstall() throws {
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        let (text, settings) = try readSettings()
        if let current = settings["statusLine"] as? [String: Any], current["command"] as? String == command {
            var updated = settings
            if let previous = try? String(contentsOf: previousURL, encoding: .utf8) {
                updated["statusLine"] = current.merging(["command": previous]) { _, new in new }
                try write(updated, edits: replacements(of: command, with: previous, in: text))
            } else {
                updated["statusLine"] = nil
                try write(updated, edits: [text.replacingOccurrences(of: insertion + ",", with: ""), text.replacingOccurrences(of: insertion, with: "")])
            }
        } else if text.contains(scriptURL.path) {
            return // The person built something of their own around the script; leave it working.
        }
        try FileManager.default.removeItem(at: folder)
    }

    // MARK: Reading limits

    /// Newest reading first; a window missing from it falls back to Claude Code's own cache in `~/.claude.json`.
    public nonisolated func limits(claudeConfig: [String: Any]?) -> [AccountUsageLimit] {
        let sources = [savedWindows(), Self.cachedWindows(claudeConfig)].compactMap { $0 }.sorted { $0.updatedAt > $1.updatedAt }
        return [("five_hour", "5-hour"), ("seven_day", "Weekly")].compactMap { key, label in
            for source in sources {
                guard let window = source.windows[key] as? [String: Any],
                      let used = (window["used_percentage"] ?? window["utilization_precise"] ?? window["utilization"]) as? NSNumber else { continue }
                return AccountUsageLimit(
                    label: label, percentUsed: used.doubleValue,
                    resetsAt: Self.milliseconds(window["resets_at"]), updatedAt: source.updatedAt
                )
            }
            return nil
        }
    }

    private typealias Windows = (updatedAt: Double, windows: [String: Any])

    private nonisolated func savedWindows() -> Windows? {
        guard let data = try? Data(contentsOf: limitsURL),
              let windows = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let saved = try? FileManager.default.attributesOfItem(atPath: limitsURL.path)[.modificationDate] as? Date else { return nil }
        return Windows(updatedAt: (saved.timeIntervalSince1970 * 1000).rounded(), windows: windows)
    }

    private nonisolated static func cachedWindows(_ config: [String: Any]?) -> Windows? {
        guard let cache = config?["cachedUsageUtilization"] as? [String: Any],
              let windows = cache["utilization"] as? [String: Any],
              let fetched = cache["fetchedAtMs"] as? NSNumber else { return nil }
        // After switching accounts the cache can still hold the other account's numbers.
        let account = (config?["oauthAccount"] as? [String: Any])?["accountUuid"] as? String
        if let account, let owner = cache["accountUuid"] as? String, owner != account { return nil }
        return Windows(updatedAt: fetched.doubleValue, windows: windows)
    }

    /// The status line gives epoch seconds, the cache an ISO date.
    private nonisolated static func milliseconds(_ raw: Any?) -> Double? {
        if let seconds = raw as? NSNumber { return seconds.doubleValue * 1000 }
        guard let text = raw as? String else { return nil }
        let iso = ISO8601DateFormatter()
        if let date = iso.date(from: text) { return date.timeIntervalSince1970 * 1000 }
        iso.formatOptions.insert(.withFractionalSeconds)
        return iso.date(from: text).map { ($0.timeIntervalSince1970 * 1000).rounded() }
    }

    // MARK: Editing settings.json

    private nonisolated func readSettings() throws -> (text: String, settings: [String: Any]) {
        guard FileManager.default.fileExists(atPath: settingsURL.path) else { return ("{}", [:]) }
        guard let text = try? String(contentsOf: settingsURL, encoding: .utf8), let settings = Self.parse(text) else { throw FeedError.unreadableSettings }
        return (text, settings)
    }

    /// Prefers a small text edit, which keeps the file's order and formatting, but only if it parses to exactly `target`.
    private nonisolated func write(_ target: [String: Any], edits: [String]) throws {
        let edited = edits.first { Self.parse($0).map { NSDictionary(dictionary: $0).isEqual(to: target) } ?? false }
        let data = try edited.map { Data($0.utf8) }
            ?? JSONSerialization.data(withJSONObject: target, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
        let file = settingsURL.resolvingSymlinksInPath() // Dotfiles are often linked in; replace the target, not the link.
        let mode = try? FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions]
        try data.write(to: file, options: .atomic)
        if let mode { try? FileManager.default.setAttributes([.posixPermissions: mode], ofItemAtPath: file.path) }
    }

    private nonisolated var insertion: String {
        "\n  \"statusLine\": { \"type\": \"command\", \"command\": \(Self.quoted(command, escapingSlashes: false)) }"
    }

    private nonisolated func inserted(into text: String, isEmpty: Bool) -> [String] {
        guard let brace = text.firstIndex(of: "{") else { return [] }
        let next = text.index(after: brace)
        return [text[..<next] + insertion + (isEmpty ? "\n" : ",") + text[next...]]
    }

    private nonisolated func replacements(of old: String, with new: String, in text: String) -> [String] {
        [false, true].map {
            text.replacingOccurrences(of: Self.quoted(old, escapingSlashes: $0), with: Self.quoted(new, escapingSlashes: false))
        }
    }

    private nonisolated static func parse(_ text: String) -> [String: Any]? {
        try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any]
    }

    private nonisolated static func quoted(_ value: String, escapingSlashes: Bool) -> String {
        let encoder = JSONEncoder()
        if !escapingSlashes { encoder.outputFormatting = .withoutEscapingSlashes }
        return (try? encoder.encode(value)).map { String(decoding: $0, as: UTF8.self) } ?? "\"\""
    }

    private nonisolated static let script = """
    #!/bin/sh
    # Added by NotchThing (Agents > Options > Live Claude limits). Turn it off there to remove it.
    # Saves only your usage limits, on this Mac, then runs your own status line if you had one.
    umask 077
    dir=$(dirname "$0")
    input=$(cat)
    tmp="$dir/limits.$$"
    trap 'rm -f "$tmp"' EXIT
    if printf '%s' "$input" | /usr/bin/plutil -extract rate_limits json -o "$tmp" - >/dev/null 2>&1; then
      mv -f "$tmp" "$dir/limits.json"
    fi
    if [ -f "$dir/previous.sh" ] && [ -z "$NOTCHTHING_STATUSLINE" ]; then
      export NOTCHTHING_STATUSLINE=1 # In case it runs this script again.
      printf '%s' "$input" | /bin/sh "$dir/previous.sh"
    fi

    """
}
