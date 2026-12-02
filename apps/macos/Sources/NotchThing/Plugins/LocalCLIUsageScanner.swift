import Foundation

public struct LocalAccountUsageInfo: Codable, Equatable, Sendable {
    public let id: String
    public let agent: String
    public let brand: String
    public let email: String
    public let plan: String
    public let percentUsed: Int
    public let detail: String

    public nonisolated init(
        id: String,
        agent: String,
        brand: String,
        email: String,
        plan: String,
        percentUsed: Int,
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

/// Safe, read-only local CLI config & session token scanner (zero browser cookie scraping, zero network calls).
public struct LocalCLIUsageScanner: AccountUsageProvider {
    public nonisolated init() {}

    public nonisolated func scanLocalAccounts() async -> [LocalAccountUsageInfo] {
        await Task.detached(priority: .utility) {
            let home = FileManager.default.homeDirectoryForCurrentUser
            var results: [LocalAccountUsageInfo] = []
            if let claude = Self.scanClaude(home: home) { results.append(claude) }
            if let codex = Self.scanCodex(home: home) { results.append(codex) }
            if let agy = Self.scanAntigravity(home: home) { results.append(agy) }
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
        let plan = (oauth?["billingType"] as? String)?.capitalized ?? "Claude Code"
        let bytesToday = recentByteActivity(in: projectsDir, ext: "jsonl", maxFiles: 24)
        let estTokens = bytesToday / 4
        let pct = min(99, max(estTokens > 0 ? 4 : 0, Int((Double(estTokens) / 2_500_000.0) * 100.0)))
        return LocalAccountUsageInfo(
            id: "claude",
            agent: "Claude Code",
            brand: "claude",
            email: email,
            plan: plan,
            percentUsed: pct,
            detail: estTokens > 0 ? "\(formatTokens(estTokens)) today" : "Idle today"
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
        let bytesToday = recentByteActivity(in: sessionsDir, ext: "jsonl", maxFiles: 24)
        let estTokens = bytesToday / 4
        let pct = min(99, max(estTokens > 0 ? 4 : 0, Int((Double(estTokens) / 2_000_000.0) * 100.0)))
        return LocalAccountUsageInfo(
            id: "codex",
            agent: "Codex",
            brand: "codex",
            email: email,
            plan: "CLI",
            percentUsed: pct,
            detail: estTokens > 0 ? "\(formatTokens(estTokens)) today" : "Idle today"
        )
    }

    private nonisolated static func scanAntigravity(home: URL) -> LocalAccountUsageInfo? {
        let accountsURL = home.appendingPathComponent(".gemini/google_accounts.json")
        let agyDir = home.appendingPathComponent(".gemini/antigravity")
        let hasDir = FileManager.default.fileExists(atPath: agyDir.path)
        let dict = readJSONDict(at: accountsURL)
        guard dict != nil || hasDir else { return nil }

        let email = (dict?["active"] as? String) ?? "Google Account"
        let brainDir = home.appendingPathComponent(".gemini/antigravity-cli/brain")
        let bytesToday = recentByteActivity(in: brainDir, ext: "jsonl", maxFiles: 16)
        let estTokens = bytesToday / 4
        let pct = min(99, max(estTokens > 0 ? 4 : 0, Int((Double(estTokens) / 4_000_000.0) * 100.0)))
        return LocalAccountUsageInfo(
            id: "antigravity",
            agent: "Antigravity",
            brand: "antigravity",
            email: email,
            plan: "Local",
            percentUsed: pct,
            detail: estTokens > 0 ? "\(formatTokens(estTokens)) today" : "Active"
        )
    }

    private nonisolated static func scanOpenCode(home: URL) -> LocalAccountUsageInfo? {
        let dir = home.appendingPathComponent(".local/share/opencode")
        guard FileManager.default.fileExists(atPath: dir.path) else { return nil }
        let auth = readJSONDict(at: dir.appendingPathComponent("auth.json"))
        let email = (auth?["email"] as? String) ?? "Local CLI"
        let bytesToday = recentByteActivity(in: dir, ext: "json", maxFiles: 20)
        let estTokens = bytesToday / 4
        let pct = min(99, max(estTokens > 0 ? 4 : 0, Int((Double(estTokens) / 2_000_000.0) * 100.0)))
        return LocalAccountUsageInfo(
            id: "opencode",
            agent: "OpenCode",
            brand: "opencode",
            email: email,
            plan: "CLI",
            percentUsed: pct,
            detail: estTokens > 0 ? "\(formatTokens(estTokens)) today" : "Ready"
        )
    }

    private nonisolated static func scanPi(home: URL) -> LocalAccountUsageInfo? {
        let dir = home.appendingPathComponent(".pi")
        guard FileManager.default.fileExists(atPath: dir.path) else { return nil }
        let auth = readJSONDict(at: dir.appendingPathComponent("agent/auth.json"))
        let email = (auth?["email"] as? String) ?? "Local CLI"
        let bytesToday = recentByteActivity(in: dir, ext: "jsonl", maxFiles: 20)
        let estTokens = bytesToday / 4
        let pct = min(99, max(estTokens > 0 ? 4 : 0, Int((Double(estTokens) / 2_000_000.0) * 100.0)))
        return LocalAccountUsageInfo(
            id: "pi",
            agent: "Pi",
            brand: "pi",
            email: email,
            plan: "CLI",
            percentUsed: pct,
            detail: estTokens > 0 ? "\(formatTokens(estTokens)) today" : "Ready"
        )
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

    private nonisolated static func recentByteActivity(in dir: URL, ext: String, maxFiles: Int) -> Int {
        guard let enumerator = FileManager.default.enumerator(
            at: dir,
            includingPropertiesForKeys: [.isDirectoryKey, .contentModificationDateKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return 0 }

        let cutoff = Calendar.current.startOfDay(for: Date())
        var totalBytes = 0
        var scanned = 0
        var visited = 0
        for case let fileURL as URL in enumerator {
            visited += 1
            if visited > 2000 { break }
            guard let vals = try? fileURL.resourceValues(forKeys: [.isDirectoryKey, .contentModificationDateKey, .fileSizeKey]) else { continue }
            if vals.isDirectory == true {
                if let mod = vals.contentModificationDate, mod < cutoff {
                    enumerator.skipDescendants()
                }
                continue
            }
            guard fileURL.pathExtension == ext,
                  let mod = vals.contentModificationDate, mod >= cutoff else { continue }
            totalBytes += vals.fileSize ?? 0
            scanned += 1
            if scanned >= maxFiles { break }
        }
        return totalBytes
    }

    private nonisolated static func formatTokens(_ count: Int) -> String {
        if count >= 1_000_000 { return String(format: "%.1fM tok", Double(count) / 1_000_000.0) }
        if count >= 1_000 { return "\(count / 1_000)k tok" }
        return "\(count) tok"
    }
}
