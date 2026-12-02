import Foundation

public struct LocalAccountUsageInfo: Codable, Equatable, Sendable {
    public let id: String
    public let agent: String
    public let brand: String
    public let email: String
    public let plan: String
    public let percentUsed: Int?
    public let detail: String

    public nonisolated init(
        id: String,
        agent: String,
        brand: String,
        email: String,
        plan: String,
        percentUsed: Int? = nil,
        detail: String
    ) {
        self.id = id
        self.agent = agent
        self.brand = brand
        self.email = email
        self.plan = plan
        self.percentUsed = percentUsed
        self.detail = detail
    }
}

/// Dependency-Inversion protocol for scanning local CLI AI assistant account metadata & token usage.
public protocol AccountUsageProvider: Sendable {
    nonisolated func scanLocalAccounts() async -> [LocalAccountUsageInfo]
}

/// Safe, read-only local CLI config & session activity scanner (zero browser cookie scraping, zero network calls).
public struct LocalCLIUsageScanner: AccountUsageProvider {
    public nonisolated init() {}

    public nonisolated func scanLocalAccounts() async -> [LocalAccountUsageInfo] {
        await Task.detached(priority: .utility) {
            let home = FileManager.default.homeDirectoryForCurrentUser
            var results: [LocalAccountUsageInfo] = []
            if let claude = Self.scanClaude(home: home) { results.append(claude) }
            if let codex = Self.scanCodex(home: home) { results.append(codex) }
            if let agy = Self.scanAntigravity(home: home) { results.append(agy) }
            if let cursor = Self.scanCursor(home: home) { results.append(cursor) }
            if let oc = Self.scanOpenCode(home: home) { results.append(oc) }
            if let pi = Self.scanPi(home: home) { results.append(pi) }
            return results
        }.value
    }

    private nonisolated static func scanClaude(home: URL) -> LocalAccountUsageInfo? {
        let cfgURL = home.appendingPathComponent(".claude.json")
        let projectsDir = home.appendingPathComponent(".claude/projects")
        let hasDir = FileManager.default.fileExists(atPath: projectsDir.path)
        let cfg = readJSONDict(at: cfgURL)
        guard cfg != nil || hasDir else { return nil }

        let oauth = cfg?["oauthAccount"] as? [String: Any]
        let email = (oauth?["emailAddress"] as? String) ?? "Local CLI"
        let rawPlan = (oauth?["subscriptionType"] as? String) ?? (oauth?["billingType"] as? String)
        let plan = formatPlanName(rawPlan, fallback: "Claude Code")
        let sessions = recentSessionCount(in: projectsDir, ext: "jsonl", maxFiles: 32, includeHidden: false)
        return LocalAccountUsageInfo(
            id: "claude",
            agent: "Claude Code",
            brand: "claude",
            email: email,
            plan: plan,
            percentUsed: nil,
            detail: formatSessionDetail(sessions, idleLabel: "Idle today")
        )
    }

    private nonisolated static func scanCodex(home: URL) -> LocalAccountUsageInfo? {
        let authURL = home.appendingPathComponent(".codex/auth.json")
        let sessionsDir = home.appendingPathComponent(".codex/sessions")
        let hasDir = FileManager.default.fileExists(atPath: sessionsDir.path)
        let auth = readJSONDict(at: authURL)
        guard auth != nil || hasDir else { return nil }

        var email = "Local CLI"
        if let tokens = auth?["tokens"] as? [String: Any],
           let idToken = tokens["id_token"] as? String,
           let jwtEmail = extractEmailFromJWT(idToken) {
            email = jwtEmail
        }
        let sessions = recentSessionCount(in: sessionsDir, ext: "jsonl", maxFiles: 32, includeHidden: false)
        return LocalAccountUsageInfo(
            id: "codex",
            agent: "Codex",
            brand: "codex",
            email: email,
            plan: "CLI",
            percentUsed: nil,
            detail: formatSessionDetail(sessions, idleLabel: "Idle today")
        )
    }

    private nonisolated static func scanAntigravity(home: URL) -> LocalAccountUsageInfo? {
        let accountsURL = home.appendingPathComponent(".gemini/google_accounts.json")
        let agyDir = home.appendingPathComponent(".gemini/antigravity")
        let brainDir = home.appendingPathComponent(".gemini/antigravity-cli/brain")
        let hasDir = FileManager.default.fileExists(atPath: agyDir.path)
            || FileManager.default.fileExists(atPath: brainDir.path)
        let dict = readJSONDict(at: accountsURL)
        guard dict != nil || hasDir else { return nil }

        let activeEmail = (dict?["active"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let email = (activeEmail?.isEmpty == false) ? (activeEmail ?? "Google Account") : "Google Account"
        let sessions = recentSessionCount(
            in: brainDir,
            ext: "jsonl",
            filenameFilter: "transcript.jsonl",
            maxFiles: 32,
            includeHidden: true
        )
        return LocalAccountUsageInfo(
            id: "antigravity",
            agent: "Antigravity",
            brand: "antigravity",
            email: email,
            plan: "Local",
            percentUsed: nil,
            detail: formatSessionDetail(sessions, idleLabel: "Ready")
        )
    }

    private nonisolated static func scanCursor(home: URL) -> LocalAccountUsageInfo? {
        let dotDir = home.appendingPathComponent(".cursor")
        let appSupportDir = home.appendingPathComponent("Library/Application Support/Cursor")
        let hasDir = FileManager.default.fileExists(atPath: dotDir.path)
            || FileManager.default.fileExists(atPath: appSupportDir.path)
        guard hasDir else { return nil }

        let projectsDir = dotDir.appendingPathComponent("projects")
        let sessions = recentSessionCount(in: projectsDir, ext: "jsonl", maxFiles: 24, includeHidden: false)
        let dbURL = appSupportDir.appendingPathComponent("User/globalStorage/state.vscdb")
        let cutoff = Calendar.current.startOfDay(for: Date())
        let dbActiveToday: Bool = {
            guard let vals = try? dbURL.resourceValues(forKeys: [.contentModificationDateKey]),
                  let mod = vals.contentModificationDate else { return false }
            return mod >= cutoff
        }()
        let detail = sessions > 0
            ? formatSessionDetail(sessions, idleLabel: "Ready")
            : (dbActiveToday ? "Active today" : "Ready")
        return LocalAccountUsageInfo(
            id: "cursor",
            agent: "Cursor",
            brand: "cursor",
            email: "Local IDE",
            plan: "IDE",
            percentUsed: nil,
            detail: detail
        )
    }

    private nonisolated static func scanOpenCode(home: URL) -> LocalAccountUsageInfo? {
        let dir = home.appendingPathComponent(".local/share/opencode")
        guard FileManager.default.fileExists(atPath: dir.path) else { return nil }
        let auth = readJSONDict(at: dir.appendingPathComponent("auth.json"))
        let email = (auth?["email"] as? String) ?? "Local CLI"
        let sessions = recentSessionCount(in: dir, ext: "json", maxFiles: 24, includeHidden: false)
        return LocalAccountUsageInfo(
            id: "opencode",
            agent: "OpenCode",
            brand: "opencode",
            email: email,
            plan: "CLI",
            percentUsed: nil,
            detail: formatSessionDetail(sessions, idleLabel: "Ready")
        )
    }

    private nonisolated static func scanPi(home: URL) -> LocalAccountUsageInfo? {
        let dir = home.appendingPathComponent(".pi")
        guard FileManager.default.fileExists(atPath: dir.path) else { return nil }
        let auth = readJSONDict(at: dir.appendingPathComponent("agent/auth.json"))
        let email = (auth?["email"] as? String) ?? "Local CLI"
        let sessions = recentSessionCount(in: dir, ext: "jsonl", maxFiles: 24, includeHidden: false)
        return LocalAccountUsageInfo(
            id: "pi",
            agent: "Pi",
            brand: "pi",
            email: email,
            plan: "CLI",
            percentUsed: nil,
            detail: formatSessionDetail(sessions, idleLabel: "Ready")
        )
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

    private nonisolated static func extractEmailFromJWT(_ token: String) -> String? {
        let parts = token.split(separator: ".")
        guard parts.count >= 2 else { return nil }
        var b64 = String(parts[1]).replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while b64.count % 4 != 0 { b64.append("=") }
        guard let data = Data(base64Encoded: b64),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return json["email"] as? String
    }

    private nonisolated static func recentSessionCount(
        in dir: URL,
        ext: String,
        filenameFilter: String? = nil,
        maxFiles: Int,
        includeHidden: Bool
    ) -> Int {
        let opts: FileManager.DirectoryEnumerationOptions = includeHidden ? [] : [.skipsHiddenFiles]
        guard let enumerator = FileManager.default.enumerator(
            at: dir,
            includingPropertiesForKeys: [.isDirectoryKey, .contentModificationDateKey],
            options: opts
        ) else { return 0 }

        let cutoff = Calendar.current.startOfDay(for: Date())
        var count = 0
        var visited = 0
        for case let fileURL as URL in enumerator {
            visited += 1
            if visited > 2000 { break }
            guard let vals = try? fileURL.resourceValues(forKeys: [.isDirectoryKey, .contentModificationDateKey]) else { continue }
            if vals.isDirectory == true {
                if let mod = vals.contentModificationDate, mod < cutoff {
                    enumerator.skipDescendants()
                }
                continue
            }
            if let filenameFilter {
                guard fileURL.lastPathComponent == filenameFilter else { continue }
            } else {
                guard fileURL.pathExtension == ext else { continue }
            }
            guard let mod = vals.contentModificationDate, mod >= cutoff else { continue }
            count += 1
            if count >= maxFiles { break }
        }
        return count
    }
}
