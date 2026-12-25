import Darwin
import Foundation
import Testing
@testable import NotchThing

/// The routes the App Store edition relies on. They run in both editions.
@Suite("Editions", .serialized)
struct EditionTests {
    @Test("Process arguments stop before the environment, which can hold secrets")
    func argumentsOnly() throws {
        var raw: [UInt8] = [2, 0, 0, 0]
        raw += Array("/bin/tool".utf8) + [0, 0, 0] + Array("tool".utf8) + [0] + Array("--flag".utf8) + [0] + Array("TOKEN=secret".utf8) + [0]
        let parsed = try #require(NativeProcessTable.parse(raw[...]))
        #expect(parsed.executable == "/bin/tool")
        #expect(parsed.list == ["tool", "--flag"])
    }

    @Test("Running processes, their folder and CPU come from the kernel")
    func processes() async throws {
        let dir = FileManager.default.temporaryDirectory.resolvingSymlinksInPath()
        let child = Process()
        child.executableURL = URL(fileURLWithPath: "/bin/sh")
        child.arguments = ["-c", "while :; do :; done # ntbusy"]
        child.currentDirectoryURL = dir
        try child.run()
        defer { child.terminate() }
        try await Task.sleep(for: .seconds(2))
        let found = await SystemProcessSnapshotProvider().captureSnapshot(matching: ["ntbusy"])
        let item = try #require(found.first { $0.pid == child.processIdentifier })
        #expect(item.cpu > 10)
        #expect(item.cwd.map { URL(fileURLWithPath: $0.replacingOccurrences(of: "~", with: URL.realHome.path)).lastPathComponent } == dir.lastPathComponent)
    }

    @Test("A remembered file survives a restart, and only the newest are kept")
    func grants() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("nt-grants-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appendingPathComponent("a.txt")
        try Data("x".utf8).write(to: file)
        let store = dir.appendingPathComponent("file-access.json")
        FileGrants(storageURL: store, isEnabled: true).remember(file)
        let next = FileGrants(storageURL: store, isEnabled: true)
        #expect(!next.has(file))
        next.restore()
        #expect(next.has(file))
        let off = dir.appendingPathComponent("off.json")
        FileGrants(storageURL: off, isEnabled: false).remember(file)
        #expect(!FileManager.default.fileExists(atPath: off.path))
    }

    @Test("Shortcut letters map to keys")
    func keyCodes() throws {
        #expect(SystemHotKeys.keyCode(for: " ") == 49)
        #expect(SystemHotKeys.keyCode(for: "n") != nil)
        #expect(SystemHotKeys.keyCode(for: "€€") == nil)
    }

    @Test("Live limits run through sh when macOS won't run our file directly")
    func limitsThroughShell() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("nt home \(UUID().uuidString)")
        try FileManager.default.createDirectory(at: home.appendingPathComponent(".claude"), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        let feed = ClaudeLimitsFeed(home: home, supportRoot: home.appendingPathComponent(".claude/notchthing"), runsThroughShell: true)
        try feed.install()
        let child = Process()
        child.executableURL = URL(fileURLWithPath: "/bin/sh")
        child.arguments = ["-c", feed.command]
        let input = Pipe()
        child.standardInput = input
        try child.run()
        input.fileHandleForWriting.write(Data(#"{"rate_limits":{"five_hour":{"used_percentage":41,"resets_at":1}}}"#.utf8))
        try input.fileHandleForWriting.close()
        child.waitUntilExit()
        #expect(feed.limits(claudeConfig: nil).first?.percentUsed == 41)
        try feed.uninstall()
        #expect(!FileManager.default.fileExists(atPath: home.appendingPathComponent(".claude/notchthing/ClaudeLimits").path))
    }
}
