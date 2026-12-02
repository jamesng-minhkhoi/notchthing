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
            let raw = Self.runCommand("/bin/ps", args: ["-axo", "pid=,pcpu=,args="])
            let parsed = Self.parsePSOutput(raw)
            let matched = ProcessMatcher.match(entries: parsed, patterns: patterns)
            guard !matched.isEmpty else { return [] }
            let cwds = Self.resolveWorkingDirectories(for: matched.map(\.pid))
            return matched.map { item in
                RunningProcessInfo(
                    pid: item.pid,
                    name: item.name,
                    command: item.command,
                    cpu: item.cpu,
                    cwd: cwds[item.pid]
                )
            }
        }.value
    }

    private nonisolated static func parsePSOutput(_ output: String) -> [RunningProcessInfo] {
        var list: [RunningProcessInfo] = []
        for rawLine in output.split(separator: "\n") {
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }
            let parts = trimmed.split(maxSplits: 2, omittingEmptySubsequences: true, whereSeparator: { $0.isWhitespace })
            guard parts.count >= 3,
                  let pid = Int32(parts[0]),
                  let cpu = Double(parts[1].replacingOccurrences(of: ",", with: ".")) else { continue }
            let args = String(parts[2])
            let execToken = args.components(separatedBy: " -").first ?? args
            let comm = URL(fileURLWithPath: execToken.trimmingCharacters(in: .whitespaces)).lastPathComponent
            list.append(RunningProcessInfo(pid: pid, name: comm, command: args, cpu: cpu))
        }
        return list
    }

    private nonisolated static func resolveWorkingDirectories(for pids: [Int32]) -> [Int32: String] {
        guard !pids.isEmpty else { return [:] }
        let pidCSV = pids.map(String.init).joined(separator: ",")
        let out = runCommand("/usr/sbin/lsof", args: ["-a", "-p", pidCSV, "-d", "cwd", "-Fn"])
        var map: [Int32: String] = [:]
        var currentPID: Int32?
        for line in out.split(separator: "\n") {
            if line.hasPrefix("p"), let pid = Int32(line.dropFirst()) {
                currentPID = pid
            } else if line.hasPrefix("n"), let pid = currentPID {
                let path = String(line.dropFirst())
                let home = NSHomeDirectory()
                let short = path.hasPrefix(home) ? "~" + path.dropFirst(home.count) : path
                map[pid] = short
            }
        }
        return map
    }

    private nonisolated static func runCommand(_ path: String, args: [String]) -> String {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: path)
        proc.arguments = args
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = Pipe()
        do {
            try proc.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            proc.waitUntilExit()
            return String(data: data, encoding: .utf8) ?? ""
        } catch {
            return ""
        }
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
