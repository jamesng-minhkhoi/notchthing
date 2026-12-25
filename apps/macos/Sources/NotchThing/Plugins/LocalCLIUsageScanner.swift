import Foundation

public struct LocalAccountUsageInfo: Codable, Equatable, Sendable {
    public let id: String
    public let agent: String
    public let brand: String
    public let email: String
    public let plan: String
    public let percentUsed: Int?
    public let detail: String
    public let sessionsToday: Int
    public let streakDays: Int
    public let sessionsLast30d: Int
    public let dailyCounts: [Int]
    public let dailyLabels: [String]
    public let limits: [AccountUsageLimit]

    public nonisolated init(
        id: String,
        agent: String,
        brand: String,
        email: String,
        plan: String,
        percentUsed: Int? = nil,
        detail: String,
        sessionsToday: Int = 0,
        streakDays: Int = 0,
        sessionsLast30d: Int = 0,
        dailyCounts: [Int] = [],
        dailyLabels: [String] = [],
        limits: [AccountUsageLimit] = []
    ) {
        self.id = id
        self.agent = agent
        self.brand = brand
        self.email = email
        self.plan = plan
        self.percentUsed = percentUsed
        self.detail = detail
        self.sessionsToday = sessionsToday
        self.streakDays = streakDays
        self.sessionsLast30d = sessionsLast30d
        self.dailyCounts = dailyCounts
        self.dailyLabels = dailyLabels
        self.limits = limits
    }
}

/// Dependency-Inversion protocol for scanning local CLI AI assistant account metadata & token usage.
public protocol AccountUsageProvider: Sendable {
    nonisolated func scanLocalAccounts() async -> [LocalAccountUsageInfo]
}

/// Safe, read-only local CLI config & 26-week daily session history scanner (zero browser cookie scraping, zero network calls).
public struct LocalCLIUsageScanner: AccountUsageProvider {
    private nonisolated static let heatmapDays = 182 // 26 weeks

    /// What it reads, relative to the home folder.
    nonisolated static let homeItems = [".claude", ".claude.json", ".codex", ".gemini", ".cursor", ".local/share/opencode", ".pi"]

    private let home: URL
    private let limitsFeed: ClaudeLimitsFeed

    public nonisolated init(home: URL = .realHome, limitsFeed: ClaudeLimitsFeed = .standard) {
        self.home = home
        self.limitsFeed = limitsFeed
    }

    /// Only what can be read counts: files the person hasn't shared yet would otherwise look like an idle account.
    public nonisolated func scanLocalAccounts() async -> [LocalAccountUsageInfo] {
        await Task.detached(priority: .utility) { [home, limitsFeed] in
            var results: [LocalAccountUsageInfo] = []
            if let claude = Self.scanClaude(home: home, limitsFeed: limitsFeed) { results.append(claude) }
            if let codex = Self.scanCodex(home: home) { results.append(codex) }
            if let agy = Self.scanAntigravity(home: home) { results.append(agy) }
            if let cursor = Self.scanCursor(home: home) { results.append(cursor) }
            if let oc = Self.scanOpenCode(home: home) { results.append(oc) }
            if let pi = Self.scanPi(home: home) { results.append(pi) }
            return results
        }.value
    }

    private nonisolated static func scanClaude(home: URL, limitsFeed: ClaudeLimitsFeed) -> LocalAccountUsageInfo? {
        let cfgURL = home.appendingPathComponent(".claude.json")
        let projectsDir = home.appendingPathComponent(".claude/projects")
        let hasDir = FileManager.default.isReadableFile(atPath: projectsDir.path)
        let cfg = readJSONDict(at: cfgURL)
        guard cfg != nil || hasDir else { return nil }

        let oauth = cfg?["oauthAccount"] as? [String: Any]
        let email = (oauth?["emailAddress"] as? String) ?? "Local CLI"
        let history = scanDailyHistory(in: projectsDir, ext: "jsonl", includeHidden: false)
        return makeInfo(
            id: "claude", agent: "Claude Code", brand: "claude", email: email, plan: claudePlan(oauth), idleLabel: "Idle today", history: history,
            limits: limitsFeed.limits(claudeConfig: cfg)
        )
    }

    private nonisolated static func scanCodex(home: URL) -> LocalAccountUsageInfo? {
        let authURL = home.appendingPathComponent(".codex/auth.json")
        let sessionsDir = home.appendingPathComponent(".codex/sessions")
        let hasDir = FileManager.default.isReadableFile(atPath: sessionsDir.path)
        let auth = readJSONDict(at: authURL)
        guard auth != nil || hasDir else { return nil }

        let claims = ((auth?["tokens"] as? [String: Any])?["id_token"] as? String).flatMap(jwtClaims)
        let email = (claims?["email"] as? String) ?? "Local CLI"
        let openAI = claims?["https://api.openai.com/auth"] as? [String: Any]
        let plan = formatPlanName(openAI?["chatgpt_plan_type"] as? String, fallback: "CLI")
        let history = scanDailyHistory(in: sessionsDir, ext: "jsonl", includeHidden: false)
        return makeInfo(id: "codex", agent: "Codex", brand: "codex", email: email, plan: plan, idleLabel: "Idle today", history: history)
    }

    private nonisolated static func scanAntigravity(home: URL) -> LocalAccountUsageInfo? {
        let accountsURL = home.appendingPathComponent(".gemini/google_accounts.json")
        let agyDir = home.appendingPathComponent(".gemini/antigravity")
        let brainDir = home.appendingPathComponent(".gemini/antigravity-cli/brain")
        let hasDir = FileManager.default.isReadableFile(atPath: agyDir.path)
            || FileManager.default.isReadableFile(atPath: brainDir.path)
        let dict = readJSONDict(at: accountsURL)
        guard dict != nil || hasDir else { return nil }

        let activeEmail = (dict?["active"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let email = (activeEmail?.isEmpty == false) ? (activeEmail ?? "Google Account") : "Google Account"
        let history = scanDailyHistory(in: brainDir, ext: "jsonl", filenameFilter: "transcript.jsonl", includeHidden: true)
        return makeInfo(id: "antigravity", agent: "Antigravity", brand: "antigravity", email: email, plan: "Local", idleLabel: "Ready", history: history)
    }

    private nonisolated static func scanCursor(home: URL) -> LocalAccountUsageInfo? {
        let dotDir = home.appendingPathComponent(".cursor")
        let appSupportDir = home.appendingPathComponent("Library/Application Support/Cursor")
        let hasDir = FileManager.default.isReadableFile(atPath: dotDir.path)
            || FileManager.default.isReadableFile(atPath: appSupportDir.path)
        guard hasDir else { return nil }

        let projectsDir = dotDir.appendingPathComponent("projects")
        let history = scanDailyHistory(in: projectsDir, ext: "jsonl", includeHidden: false)
        let dbURL = appSupportDir.appendingPathComponent("User/globalStorage/state.vscdb")
        let cutoff = Calendar.current.startOfDay(for: Date())
        let dbActiveToday: Bool = {
            guard let vals = try? dbURL.resourceValues(forKeys: [.contentModificationDateKey]),
                  let mod = vals.contentModificationDate else { return false }
            return mod >= cutoff
        }()
        let idleLabel = dbActiveToday ? "Active today" : "Ready"
        return makeInfo(id: "cursor", agent: "Cursor", brand: "cursor", email: "Local IDE", plan: "IDE", idleLabel: idleLabel, history: history)
    }

    private nonisolated static func scanOpenCode(home: URL) -> LocalAccountUsageInfo? {
        let dir = home.appendingPathComponent(".local/share/opencode")
        guard FileManager.default.isReadableFile(atPath: dir.path) else { return nil }
        let auth = readJSONDict(at: dir.appendingPathComponent("auth.json"))
        let email = (auth?["email"] as? String) ?? "Local CLI"
        let history = scanDailyHistory(in: dir, ext: "json", includeHidden: false)
        return makeInfo(id: "opencode", agent: "OpenCode", brand: "opencode", email: email, plan: "CLI", idleLabel: "Ready", history: history)
    }

    private nonisolated static func scanPi(home: URL) -> LocalAccountUsageInfo? {
        let dir = home.appendingPathComponent(".pi")
        guard FileManager.default.isReadableFile(atPath: dir.path) else { return nil }
        let auth = readJSONDict(at: dir.appendingPathComponent("agent/auth.json"))
        let email = (auth?["email"] as? String) ?? "Local CLI"
        let history = scanDailyHistory(in: dir, ext: "jsonl", includeHidden: false)
        return makeInfo(id: "pi", agent: "Pi", brand: "pi", email: email, plan: "CLI", idleLabel: "Ready", history: history)
    }

    private struct DailyHistory {
        let today: Int
        let streak: Int
        let last30d: Int
        let counts: [Int]
        let labels: [String]
    }

    private nonisolated static func makeInfo(
        id: String,
        agent: String,
        brand: String,
        email: String,
        plan: String,
        idleLabel: String,
        history: DailyHistory,
        limits: [AccountUsageLimit] = []
    ) -> LocalAccountUsageInfo {
        LocalAccountUsageInfo(
            id: id,
            agent: agent,
            brand: brand,
            email: email,
            plan: plan,
            percentUsed: nil,
            detail: formatSessionDetail(history.today, idleLabel: idleLabel),
            sessionsToday: history.today,
            streakDays: history.streak,
            sessionsLast30d: history.last30d,
            dailyCounts: history.counts,
            dailyLabels: history.labels,
            limits: limits
        )
    }

    /// `organizationType` names the plan (`claude_max`) and the rate limit tier its size (`default_claude_max_5x`).
    /// `billingType` only says how it is paid, so it is the last resort.
    nonisolated static func claudePlan(_ oauth: [String: Any]?) -> String {
        guard let type = oauth?["organizationType"] as? String, type.hasPrefix("claude_") else {
            let raw = (oauth?["subscriptionType"] as? String) ?? (oauth?["billingType"] as? String)
            return formatPlanName(raw, fallback: "Claude Code")
        }
        let name = formatPlanName(String(type.dropFirst("claude_".count)), fallback: "Claude Code")
        let tier = (oauth?["userRateLimitTier"] as? String) ?? (oauth?["organizationRateLimitTier"] as? String) ?? ""
        guard tier.contains(type), let size = tier.split(separator: "_").last, size.hasSuffix("x"), Int(size.dropLast()) != nil else { return name }
        return "\(name) \(size)"
    }

    private nonisolated static func formatPlanName(_ raw: String?, fallback: String) -> String {
        guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return fallback
        }
        switch raw.lowercased() {
        case "stripe_subscription": return "Subscription"
        case "pro": return "Pro"
        case "max": return "Max"
        case "team": return "Team"
        case "enterprise": return "Enterprise"
        case "api": return "API"
        default:
            return raw.replacingOccurrences(of: "_", with: " ").capitalized
        }
    }

    private nonisolated static func formatSessionDetail(_ count: Int, idleLabel: String) -> String {
        guard count > 0 else { return idleLabel }
        return count == 1 ? "1 session today" : "\(count) sessions today"
    }

    private nonisolated static func readJSONDict(at url: URL) -> [String: Any]? {
        guard let data = try? Data(contentsOf: url),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return obj
    }

    private nonisolated static func jwtClaims(_ token: String) -> [String: Any]? {
        let parts = token.split(separator: ".")
        guard parts.count >= 2 else { return nil }
        var b64 = String(parts[1]).replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while b64.count % 4 != 0 { b64.append("=") }
        guard let data = Data(base64Encoded: b64) else { return nil }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }

    private nonisolated static func scanDailyHistory(
        in dir: URL,
        ext: String,
        filenameFilter: String? = nil,
        includeHidden: Bool
    ) -> DailyHistory {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: Date())
        let totalDays = heatmapDays
        let windowStart = cal.date(byAdding: .day, value: -(totalDays - 1), to: todayStart) ?? todayStart
        var counts = Array(repeating: 0, count: totalDays)

        let opts: FileManager.DirectoryEnumerationOptions = includeHidden ? [] : [.skipsHiddenFiles]
        if let enumerator = FileManager.default.enumerator(
            at: dir,
            includingPropertiesForKeys: [.isDirectoryKey, .contentModificationDateKey],
            options: opts
        ) {
            var visited = 0
            for case let fileURL as URL in enumerator {
                visited += 1
                if visited > 2500 { break }
                guard let vals = try? fileURL.resourceValues(forKeys: [.isDirectoryKey, .contentModificationDateKey]) else { continue }
                if vals.isDirectory == true {
                    if let mod = vals.contentModificationDate, mod < windowStart {
                        enumerator.skipDescendants()
                    }
                    continue
                }
                if let filenameFilter {
                    guard fileURL.lastPathComponent == filenameFilter else { continue }
                } else {
                    guard fileURL.pathExtension == ext else { continue }
                }
                guard let mod = vals.contentModificationDate, mod >= windowStart else { continue }
                let dayStart = cal.startOfDay(for: mod)
                let offset = cal.dateComponents([.day], from: windowStart, to: dayStart).day ?? -1
                if offset >= 0 && offset < totalDays {
                    counts[offset] += 1
                }
            }
        }

        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "EEE MMM d"
        var labels: [String] = []
        labels.reserveCapacity(totalDays)
        for idx in 0..<totalDays {
            let day = cal.date(byAdding: .day, value: idx, to: windowStart) ?? todayStart
            let c = counts[idx]
            let noun = c == 1 ? "session" : "sessions"
            labels.append("\(fmt.string(from: day)) · \(c) \(noun)")
        }

        let today = counts.last ?? 0
        let last30d = counts.suffix(30).reduce(0, +)
        var streak = 0
        var cursor = totalDays - 1
        if cursor >= 0 && counts[cursor] == 0 { cursor -= 1 }
        while cursor >= 0 && counts[cursor] > 0 {
            streak += 1
            cursor -= 1
        }
        return DailyHistory(today: today, streak: streak, last30d: last30d, counts: counts, labels: labels)
    }
}
