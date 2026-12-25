import Foundation

/// Normalized OS process snapshot item delivered to plugins with `processes` permission.
public struct RunningProcessInfo: Codable, Equatable, Hashable, Sendable {
    public let pid: Int32
    public let name: String
    public let command: String
    public let cpu: Double
    public let cwd: String?

    public nonisolated init(pid: Int32, name: String, command: String, cpu: Double, cwd: String? = nil) {
        self.pid = pid
        self.name = name
        self.command = command
        self.cpu = cpu
        self.cwd = cwd
    }
}

/// Dependency-Inverted process scanner contract (production BSD/lsof vs deterministic test mock).
public protocol ProcessSnapshotProvider: Sendable {
    func captureSnapshot(matching patterns: [String]) async -> [RunningProcessInfo]
}

/// Pure pattern matcher shared by production and test providers (zero hardcoded plugin names).
public enum ProcessMatcher {
    public nonisolated static func match(
        entries: [RunningProcessInfo],
        patterns: [String],
        excludingPID: Int32 = ProcessInfo.processInfo.processIdentifier
    ) -> [RunningProcessInfo] {
        let regexes = compiledRegexes(for: patterns)
        guard !regexes.isEmpty else { return [] }

        var seenPIDs: Set<Int32> = []
        var results: [RunningProcessInfo] = []
        for item in entries {
            guard item.pid != excludingPID, !seenPIDs.contains(item.pid) else { continue }
            let hayName = item.name.lowercased()
            let hayCmd = item.command.lowercased()
            if hayCmd.contains("/bin/ps ") || hayCmd.contains("/usr/sbin/lsof ") { continue }
            let isSystemDaemon = hayCmd.hasPrefix("/usr/sbin/")
                || hayCmd.hasPrefix("/usr/libexec/")
                || hayCmd.hasPrefix("/system/library/")
            if isSystemDaemon { continue }
            let isBackgroundHelper = hayCmd.contains("--chrome-native-host")
                || hayCmd.contains("chrome-extension://")
                || hayCmd.contains("extension-host")
                || hayCmd.contains("worker-service")
                || hayCmd.contains(" --daemon")
                || hayCmd.contains("serve --service")
                || hayCmd.contains(" helper (")
                || hayCmd.contains(" helper.app/")
                || hayCmd.contains("crashpad")
                || hayCmd.contains("shipit")
            if isBackgroundHelper { continue }
            if regexes.contains(where: { matchesBoundary(hayName, regex: $0) || matchesBoundary(hayCmd, regex: $0) }) {
                seenPIDs.insert(item.pid)
                results.append(item)
            }
        }
        return results
    }

    private nonisolated static func compiledRegexes(for patterns: [String]) -> [NSRegularExpression] {
        patterns.compactMap { raw in
            let p = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !p.isEmpty else { return nil }
            let escaped = NSRegularExpression.escapedPattern(for: p)
            return try? NSRegularExpression(pattern: "(?<![a-z0-9])\(escaped)(?![a-z0-9])")
        }
    }

    private nonisolated static func matchesBoundary(_ text: String, regex: NSRegularExpression) -> Bool {
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.firstMatch(in: text, range: range) != nil
    }
}

/// Production macOS process scanner running off MainActor; resolves `cwd` only for matched PIDs.
public struct SystemProcessSnapshotProvider: ProcessSnapshotProvider {
    public init() {}

    public nonisolated func captureSnapshot(matching patterns: [String]) async -> [RunningProcessInfo] {
        guard !patterns.isEmpty else { return [] }
        return await Task.detached(priority: .utility) {
            let entries = NativeProcessTable.entries().map { Self.info(pid: $0.pid, command: $0.command) }
            return ProcessMatcher.match(entries: entries, patterns: patterns).map { item in
                RunningProcessInfo(
                    pid: item.pid,
                    name: item.name,
                    command: item.command,
                    cpu: NativeProcessTable.cpu(of: item.pid),
                    cwd: NativeProcessTable.workingDirectory(of: item.pid).map(Self.shortened)
                )
            }
        }.value
    }

    private nonisolated static func info(pid: Int32, command: String) -> RunningProcessInfo {
        let execToken = command.components(separatedBy: " -").first ?? command
        let name = URL(fileURLWithPath: execToken.trimmingCharacters(in: .whitespaces)).lastPathComponent
        return RunningProcessInfo(pid: pid, name: name, command: command, cpu: 0)
    }

    private nonisolated static func shortened(_ path: String) -> String {
        let home = URL.realHome.path
        return path.hasPrefix(home) ? "~" + path.dropFirst(home.count) : path
    }
}

/// Deterministic mock scanner for Swift unit tests (zero OS shell calls).
public struct MockProcessSnapshotProvider: ProcessSnapshotProvider {
    private let fixtures: [RunningProcessInfo]

    public init(fixtures: [RunningProcessInfo]) {
        self.fixtures = fixtures
    }

    public nonisolated func captureSnapshot(matching patterns: [String]) async -> [RunningProcessInfo] {
        ProcessMatcher.match(entries: fixtures, patterns: patterns, excludingPID: -1)
    }
}
