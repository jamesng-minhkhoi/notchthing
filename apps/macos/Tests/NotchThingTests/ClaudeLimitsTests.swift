import Foundation
import Testing
@testable import NotchThing

@Suite("ClaudeLimits")
struct ClaudeLimitsTests {
    private struct Sandbox {
        let home: URL
        let support: URL
        let feed: ClaudeLimitsFeed
        var settings: URL { home.appendingPathComponent(".claude/settings.json") }
        var limits: URL { support.appendingPathComponent("ClaudeLimits/limits.json") }

        init(settings text: String?) throws {
            home = FileManager.default.temporaryDirectory.appendingPathComponent("nt-limits-\(UUID().uuidString)")
            support = home.appendingPathComponent("Application Support/NotchThing") // The space matters.
            feed = ClaudeLimitsFeed(home: home, supportRoot: support)
            try FileManager.default.createDirectory(at: home.appendingPathComponent(".claude"), withIntermediateDirectories: true)
            if let text { try text.write(to: settings, atomically: true, encoding: .utf8) }
        }

        func text() throws -> String { try String(contentsOf: settings, encoding: .utf8) }

        /// Runs the installed status line the way Claude Code does: through a shell, JSON on stdin.
        func runStatusLine(_ input: String) throws -> String {
            let json = try JSONSerialization.jsonObject(with: Data(contentsOf: settings)) as? [String: Any]
            let command = try #require((json?["statusLine"] as? [String: Any])?["command"] as? String)
            let process = Process(), stdin = Pipe(), stdout = Pipe()
            process.executableURL = URL(fileURLWithPath: "/bin/sh")
            process.arguments = ["-c", command]
            process.standardInput = stdin
            process.standardOutput = stdout
            try process.run()
            stdin.fileHandleForWriting.write(Data(input.utf8))
            try stdin.fileHandleForWriting.close()
            let out = stdout.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            #expect(process.terminationStatus == 0)
            return String(decoding: out, as: UTF8.self)
        }
    }

    private static let original = "{\n  \"model\": \"opus\",\n  \"env\": { \"B\": \"1\", \"A\": \"a/b\" }\n}\n"

    @Test("Installs without disturbing settings.json, saves limits, and restores the file exactly")
    func installAndRemove() throws {
        let box = try Sandbox(settings: Self.original)
        try box.feed.install()
        try box.feed.install() // Twice must not chain it to itself.
        #expect(try box.text().hasSuffix("\"model\": \"opus\",\n  \"env\": { \"B\": \"1\", \"A\": \"a/b\" }\n}\n"))

        let shown = try box.runStatusLine(#"{"cwd":"/secret","rate_limits":{"five_hour":{"used_percentage":23.5,"resets_at":1738425600}}}"#)
        #expect(shown.isEmpty)
        #expect(try !String(contentsOf: box.limits, encoding: .utf8).contains("secret"))
        let limit = try #require(box.feed.limits(claudeConfig: nil).first)
        #expect(limit.label == "5-hour" && limit.percentUsed == 23.5 && limit.resetsAt == 1_738_425_600_000)

        // Before the first reply there are no limits: keep the last ones.
        _ = try box.runStatusLine(#"{"cwd":"/secret"}"#)
        #expect(box.feed.limits(claudeConfig: nil).count == 1)

        try box.feed.uninstall()
        #expect(try box.text() == Self.original)
        #expect(!FileManager.default.fileExists(atPath: box.limits.path))
    }

    @Test("Keeps running a status line the person already had, and gives it back")
    func chainsExistingStatusLine() throws {
        let text = #"{"statusLine":{"type":"command","command":"cat | wc -c | tr -d ' ' && echo \"it's mine\"","padding":2},"model":"opus"}"#
        let box = try Sandbox(settings: text)
        try box.feed.install()
        #expect(try box.text().contains("\"padding\":2"))
        #expect(try box.runStatusLine(#"{"a":1}"#) == "7\nit's mine\n")
        try box.feed.uninstall()
        #expect(try box.text() == text)
    }

    @Test("Never loops when the person's own status line runs this script")
    func wrappedScriptTerminates() throws {
        let box = try Sandbox(settings: nil)
        try box.feed.install()
        let wrapped = try JSONSerialization.data(withJSONObject: ["statusLine": ["type": "command", "command": box.feed.command + "; echo mine"]])
        try wrapped.write(to: box.settings)
        try box.feed.install()
        #expect(try Data(contentsOf: box.settings) == wrapped)
        #expect(try box.runStatusLine("{}") == "mine\n")

        // Hidden one level down, in a file of their own.
        let own = box.home.appendingPathComponent("own.sh")
        try "\(box.feed.command); echo own".write(to: own, atomically: true, encoding: .utf8)
        try #"{"statusLine":{"type":"command","command":"sh \#(own.path)"}}"#.write(to: box.settings, atomically: true, encoding: .utf8)
        try box.feed.install()
        #expect(try box.runStatusLine("{}") == "own\n")
    }

    @Test("Leaves a broken settings.json and a later status line alone")
    func neverClobbers() throws {
        let broken = try Sandbox(settings: "{ // mine\n}")
        #expect(throws: ClaudeLimitsFeed.FeedError.self) { try broken.feed.install() }
        #expect(try broken.text() == "{ // mine\n}")

        let changed = try Sandbox(settings: nil)
        try changed.feed.install()
        try #"{"statusLine":{"type":"command","command":"mine"}}"#.write(to: changed.settings, atomically: true, encoding: .utf8)
        try changed.feed.uninstall()
        #expect(try changed.text().contains("mine"))
    }

    @Test("Edits the target of a linked settings.json and keeps its permissions")
    func followsSymlink() throws {
        let box = try Sandbox(settings: nil)
        let real = box.home.appendingPathComponent("dotfiles.json")
        try Self.original.write(to: real, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: real.path)
        try FileManager.default.createSymbolicLink(at: box.settings, withDestinationURL: real)
        try box.feed.install()
        #expect(try FileManager.default.destinationOfSymbolicLink(atPath: box.settings.path) == real.path)
        let attributes = try FileManager.default.attributesOfItem(atPath: real.path)
        #expect(attributes[.posixPermissions] as? Int == 0o600)
        #expect(try String(contentsOf: real, encoding: .utf8).contains("statusline.sh"))
    }

    @Test("Falls back to Claude Code's cache per window, but not to another account's")
    func cacheFallback() throws {
        let box = try Sandbox(settings: "{}")
        func config(owner: String) -> [String: Any] {
            ["oauthAccount": ["accountUuid": "me"], "cachedUsageUtilization": [
                "fetchedAtMs": 1000, "accountUuid": owner,
                "utilization": ["five_hour": ["utilization": 10, "resets_at": "2026-12-23T22:50:00+00:00"], "seven_day": ["utilization": 40, "utilization_precise": 40.4, "resets_at": NSNull()]]
            ]]
        }
        let cached = box.feed.limits(claudeConfig: config(owner: "me"))
        #expect(cached.map(\.percentUsed) == [10, 40.4])
        #expect(cached[0].resetsAt == 1_798_066_200_000 && cached[1].resetsAt == nil)
        #expect(box.feed.limits(claudeConfig: config(owner: "other")).isEmpty)

        try box.feed.install()
        _ = try box.runStatusLine(#"{"rate_limits":{"seven_day":{"used_percentage":55,"resets_at":1798200000}}}"#)
        #expect(box.feed.limits(claudeConfig: config(owner: "me")).map(\.percentUsed) == [10, 55])
    }

    @Test("Reads the plan, not the payment method", arguments: [
        ("claude_max", "default_claude_max_5x", "Max 5x"), ("claude_max", "default_claude_max_20x", "Max 20x"),
        ("claude_max", nil, "Max"), ("claude_pro", "default_claude_ai", "Pro"), ("claude_team", nil, "Team"),
        ("claude_enterprise", nil, "Enterprise"), (nil, nil, "Subscription")
    ] as [(String?, String?, String)])
    func claudePlans(type: String?, tier: String?, expected: String) {
        var oauth: [String: Any] = ["billingType": "stripe_subscription"]
        oauth["organizationType"] = type
        oauth["organizationRateLimitTier"] = tier
        #expect(LocalCLIUsageScanner.claudePlan(oauth) == expected)
    }

    @Test("Reads the Codex plan and email from its sign-in token")
    func codexPlan() async throws {
        let box = try Sandbox(settings: nil)
        let claims = #"{"email":"me@example.com","https://api.openai.com/auth":{"chatgpt_plan_type":"plus"}}"#
        let dir = box.home.appendingPathComponent(".codex")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try #"{"tokens":{"id_token":"h.\#(Data(claims.utf8).base64EncodedString()).s"}}"#
            .write(to: dir.appendingPathComponent("auth.json"), atomically: true, encoding: .utf8)
        let accounts = await LocalCLIUsageScanner(home: box.home, limitsFeed: box.feed).scanLocalAccounts()
        let codex = try #require(accounts.first { $0.id == "codex" })
        #expect(codex.plan == "Plus" && codex.email == "me@example.com")
    }

    @Test("The options toggle installs the feed, disabling the plugin removes it, and a failure turns the toggle back off")
    @MainActor
    func toggleDrivesTheFeed() throws {
        let enabled = UserDefaults.standard.object(forKey: "nt.enabledPlugins")
        defer { UserDefaults.standard.set(enabled, forKey: "nt.enabledPlugins") }
        let fixture = try HUDFixture(plugins: ["agent-monitor"], music: false)
        let runtime = fixture.runtime, id = fixture.id("agent-monitor")
        let root = runtime.pluginsDirectory.deletingLastPathComponent()
        let settings = root.appendingPathComponent(".claude/settings.json")
        func isOn() -> Bool { runtime.host.storageStore.allPreferences(pluginId: id, specs: [])["liveLimits"] == .bool(true) }
        func turnOn() {
            runtime.host.storageStore.setPreference(pluginId: id, key: "liveLimits", value: .bool(true))
            runtime.notifyPreferencesChanged(pluginId: id)
        }
        turnOn() // No Claude Code here yet.
        #expect(!isOn() && runtime.installError != nil)

        try FileManager.default.createDirectory(at: settings.deletingLastPathComponent(), withIntermediateDirectories: true)
        turnOn()
        #expect(isOn() && runtime.installError == nil)
        #expect(try String(contentsOf: settings, encoding: .utf8).contains("statusline.sh"))

        fixture.act("agent-monitor", "open_options")
        #expect(runtime.pendingDeepLink == .options(pluginId: id))

        runtime.setPluginEnabled(id, enabled: false)
        #expect(try !String(contentsOf: settings, encoding: .utf8).contains("statusLine"))
    }
}
