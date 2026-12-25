import AppKit
import Foundation
import SwiftUI
import Testing
@testable import NotchThing

/// A panel that counts as key without taking the person's focus.
private final class KeyPanel: NSPanel {
    override var isKeyWindow: Bool { true }
    override var canBecomeKey: Bool { true }
}

private final class KeyNotchPanel: NotchPanel {
    override var isKeyWindow: Bool { true }
}

/// Regressions for the second review of 25 December 2026: library, player, drops, closed notch, Overview.
@Suite("CanvasFixes", .serialized)
@MainActor
struct CanvasFixesTests {
    private func url(_ text: String) throws -> URL { try #require(URL(string: text)) }

    private func library(_ count: Int = 5) throws -> LibraryStore {
        let store = LibraryStore(storageURL: nil)
        for i in (1...count).reversed() {
            _ = store.addTrack(title: "T\(i)", artist: "A", source: .youtube, url: try url("https://youtu.be/vid\(i)"))
        }
        return store
    }

    private func titles(_ store: LibraryStore) -> [String] { store.tracks.map(\.title) }

    // MARK: Library

    @Test("Taking a song off Up Next keeps it in the library")
    func queueRemoval() throws {
        let store = try library()
        store.enqueueNext(store.tracks[2])
        store.removeFromQueue(store.tracks[2])
        #expect(store.upNextQueue.isEmpty)
        #expect(titles(store) == ["T1", "T2", "T3", "T4", "T5"])
    }

    @Test("Undo puts a removed song back where it was")
    func undoPlace() throws {
        let store = try library()
        store.removeTrack(store.tracks[3])
        #expect(titles(store) == ["T1", "T2", "T3", "T5"])
        #expect(store.undoLastDelete()?.title == "T4")
        #expect(titles(store) == ["T1", "T2", "T3", "T4", "T5"])
        #expect(store.undoLastDelete() == nil)
    }

    @Test("Locating a moved file keeps the same entry, folder and heart")
    func relocate() throws {
        let store = LibraryStore(storageURL: nil)
        _ = store.addTrack(title: "Moved", artist: "A", source: .local, url: URL(fileURLWithPath: "/old/a.mp3"), folderName: "Work")
        _ = store.addTrack(title: "Other", artist: "A", source: .local, url: URL(fileURLWithPath: "/new/b.mp3"))
        let moved = store.tracks[1]
        store.toggleFavorite(moved)
        #expect(store.relocate(moved, to: URL(fileURLWithPath: "/new/b.mp3"), bookmarkData: nil) == nil)
        let updated = try #require(store.relocate(moved, to: URL(fileURLWithPath: "/new/a.mp3"), bookmarkData: nil))
        #expect(updated.id == moved.id && updated.folderName == "Work" && updated.isFavorite)
        #expect(URL(string: updated.urlString)?.path == "/new/a.mp3")
        #expect(store.tracks.count == 2)
    }

    @Test("Up Next can be searched")
    func queueSearch() throws {
        let store = try library()
        store.enqueueNext(store.tracks[1])
        store.enqueueNext(store.tracks[3])
        #expect(store.filteredTracks(query: "t4", folder: nil, tag: nil, in: store.upNextQueue).map(\.title) == ["T4"])
    }

    @Test("A damaged library is reported once and its file is kept")
    func damagedLibrary() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("nt-damaged-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appendingPathComponent("library.json")
        try Data("not json".utf8).write(to: file)
        #expect(LibraryStore(storageURL: file).damageNotice != nil)
        #expect(LibraryStore(storageURL: file).damageNotice == nil)
        let kept = try FileManager.default.contentsOfDirectory(atPath: dir.path)
        #expect(kept.count == 1 && kept[0].hasPrefix("library.corrupt."))
    }

    /// The real Library in a panel, driven with real events.
    private final class LibraryRig {
        let panel: NSPanel

        init(_ store: LibraryStore) async throws {
            panel = KeyPanel(
                contentRect: NSRect(x: 0, y: 0, width: 560, height: 440), styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered, defer: false
            )
            let host = NSHostingView(rootView: SpotlightLibraryView(
                library: store, playback: PlaybackEngine(enableSystemAdapters: false), onImportFiles: {}, onOpenSettings: {}, onClose: {}
            ))
            panel.contentView = host
            panel.orderFrontRegardless()
            try await Task.sleep(for: .milliseconds(600))
            if !(panel.firstResponder is NSTextView), let field = CanvasFixesTests.field(in: host) { panel.makeFirstResponder(field) }
            try #require(panel.firstResponder is NSTextView)
        }

        func press(_ character: String, _ code: UInt16, _ modifiers: NSEvent.ModifierFlags = []) async throws {
            let event = try #require(NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0, windowNumber: panel.windowNumber,
                context: nil, characters: character, charactersIgnoringModifiers: character, isARepeat: false, keyCode: code
            ))
            if modifiers.isEmpty || !panel.performKeyEquivalent(with: event) { panel.sendEvent(event) }
            try await Task.sleep(for: .milliseconds(200))
        }

        func click(x: CGFloat, fromTop y: CGFloat) async throws {
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                panel.sendEvent(try #require(NSEvent.mouseEvent(
                    with: type, location: NSPoint(x: x, y: 440 - y), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: panel.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
                )))
            }
            try await Task.sleep(for: .milliseconds(500))
        }
    }

    @Test("⌘⌫ removes the chosen song while the search box has focus, then picks its neighbour")
    func removeKey() async throws {
        let store = try library()
        let rig = try await LibraryRig(store)
        defer { rig.panel.orderOut(nil) }
        try await rig.press(String(try #require(UnicodeScalar(NSDownArrowFunctionKey))), 125)
        try await rig.press("\u{7f}", 51)
        #expect(store.tracks.count == 5, "plain ⌫ belongs to the search box")
        try await rig.press("\u{7f}", 51, .command)
        #expect(titles(store) == ["T1", "T3", "T4", "T5"])
        try await rig.press("\u{7f}", 51, .command)
        #expect(titles(store) == ["T1", "T4", "T5"])
        try await rig.press("4", 21)
        try await rig.press("\u{7f}", 51, .command)
        #expect(store.tracks.count == 3, "with something typed, ⌘⌫ clears the box")
    }

    @Test("Switching to Up Next chooses its first song, so ⌘⌫ takes that one off")
    func tabSelection() async throws {
        let store = try library()
        store.enqueueNext(store.tracks[2])
        let rig = try await LibraryRig(store)
        defer { rig.panel.orderOut(nil) }
        try await rig.click(x: 128, fromTop: 58)
        try await rig.press("\u{7f}", 51, .command)
        #expect(store.upNextQueue.isEmpty)
        #expect(store.tracks.count == 5)
    }

    private static func field(in view: NSView) -> NSTextField? {
        if let field = view as? NSTextField, field.isEditable { return field }
        return view.subviews.lazy.compactMap { field(in: $0) }.first
    }

    // MARK: Player

    @Test("Play, next and previous control the app that is playing, and pausing keeps it on screen")
    func mirrorControls() throws {
        let engine = PlaybackEngine(enableSystemAdapters: false)
        var sent: [String] = []
        engine.onExternalCommand = { sent.append("\($1.rawValue) \($0.rawValue)") }
        engine.prime(TrackRecord(title: "Mine", artist: "Me", source: .youtube, urlString: "https://youtu.be/x"))
        engine.updateExternalMirror(title: "Theirs", artist: "Band", isExternalPlaying: true, player: .spotify)
        #expect(engine.showsPause && engine.externalSubtitle == "Band · playing in Spotify")
        engine.togglePlayPause()
        #expect(engine.isMirroring && !engine.showsPause && engine.externalSubtitle == "Band · paused in Spotify")
        engine.controlExternalPlayer(.next)
        #expect(!engine.showsPause)
        engine.pause()
        #expect(sent == ["Spotify playpause", "Spotify next track"])
        engine.updateExternalMirror(title: nil, artist: nil, isExternalPlaying: false)
        #expect(engine.status == .stopped && engine.externalPlayer == nil)
    }

    @Test("Play tries a failed song again")
    func retry() {
        let engine = PlaybackEngine(enableSystemAdapters: false)
        engine.prime(TrackRecord(title: "Mine", artist: "Me", source: .youtube, urlString: "https://youtu.be/x"))
        engine.markError(PlaybackEngine.fileMovedMessage)
        #expect(engine.isFileMissing)
        engine.togglePlayPause()
        #expect(engine.status == .playing)
        engine.stop()
    }

    @Test("Skipping songs that fail ends after each has failed once")
    func failuresEnd() throws {
        let store = try library(4)
        store.enqueueNext(store.tracks[2])
        let engine = PlaybackEngine(enableSystemAdapters: false)
        engine.play(store.tracks[0])
        var tried = ["T1"]
        engine.markError("Playback failed")
        while let next = store.nextTrack(after: engine.currentTrack, skipping: engine.failedTrackIDs), tried.count < 20 {
            store.removeFromQueue(next)
            tried.append(next.title)
            engine.play(next)
            engine.markError("Playback failed")
        }
        #expect(tried == ["T1", "T3", "T4", "T2"])
        engine.play(store.tracks[0])
        #expect(!engine.failedTrackIDs.isEmpty, "starting is not the same as playing")
        engine.updateWebProgress(elapsed: 1, duration: 100)
        #expect(engine.failedTrackIDs.isEmpty)
        engine.stop()
    }

    @Test("The sleep timer keeps the chosen length selected as it runs down")
    func sleepChoice() async throws {
        let engine = PlaybackEngine(enableSystemAdapters: false)
        engine.setSleepTimer(minutes: 15)
        try await Task.sleep(for: .milliseconds(1300))
        #expect(engine.sleepTimerMinutes == 15)
        #expect((engine.sleepTimerRemaining ?? 900) < 900)
        engine.setSleepTimer(minutes: nil)
        #expect(engine.sleepTimerMinutes == nil && engine.sleepTimerRemaining == nil)
    }

    @Test("SoundCloud carries on from where it was, and its address can't break the page")
    func soundCloudPage() throws {
        let page = try #require(SoundCloudPage.html(trackURL: "https://soundcloud.com/a/b?x=1&y=\"><script>", startAt: 83))
        #expect(page.contains("start=83000"))
        #expect(!page.contains("y=\"><script>"))
        #expect(try #require(SoundCloudPage.html(trackURL: "https://soundcloud.com/a/b")).contains("start=0"))
    }

    // MARK: Drop and paste

    @Test("A link, a song in a sentence and plain text are told apart")
    func content() async throws {
        #expect(NotchDropLoader.content(ofText: " https://example.com/article \n").urls == [try url("https://example.com/article")])
        let sentence = NotchDropLoader.content(ofText: "listen to https://youtu.be/dQw4w9WgXcQ tonight")
        #expect(sentence.urls.isEmpty && sentence.text == "listen to https://youtu.be/dQw4w9WgXcQ tonight", "a plugin gets it whole")
        let song = await NotchDropLoader.songs(in: sentence)
        #expect(song.urls.count == 1 && song.text == nil)
        #expect(NotchDropLoader.content(ofText: "read https://example.com/a later").text == "read https://example.com/a later")
        #expect(NotchDropLoader.content(ofText: "Note: call back").text == "Note: call back")
        #expect(NotchDropLoader.content(ofText: "  \n").isEmpty)
    }

    @Test("A folder is opened only for the library")
    func folders() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("nt-folder-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        for name in ["a.mp3", "b.mp3"] { try Data().write(to: dir.appendingPathComponent(name)) }
        let pasteboard = NSPasteboard(name: .init("nt-test-\(UUID().uuidString)"))
        defer { pasteboard.releaseGlobally() }
        pasteboard.clearContents()
        pasteboard.writeObjects([dir as NSURL])
        let dropped = NotchDropLoader.content(from: pasteboard)
        #expect(dropped.urls.map(\.lastPathComponent) == [dir.lastPathComponent])
        #expect(await NotchDropLoader.songs(in: dropped).urls.count == 2)
    }

    @Test("Text goes to the plugin the drop target names, and a text-only plugin is still offered")
    func textTarget() throws {
        let fixture = try HUDFixture(plugins: ["quick-notes", "file-shelf", "world-clock"], music: true)
        let all = fixture.runtime.host.manifests
        let notes = all.filter { $0.id == fixture.id("quick-notes") }
        #expect(PluginRuntimeCoordinator.textTarget(among: notes + all) == fixture.id("file-shelf"))
        #expect(PluginRuntimeCoordinator.textTarget(among: notes) == fixture.id("quick-notes"))
        #expect(PluginRuntimeCoordinator.dropPlugins(among: notes).map(\.shortName) == ["Notes"])
        #expect(PluginRuntimeCoordinator.dropPlugins(among: all.filter { $0.id == fixture.id("world-clock") }).isEmpty)
    }

    @Test("With music on, links and text go to the plugin that takes them, or to the one dropped on")
    func routing() throws {
        let fixture = try HUDFixture(plugins: ["quick-notes", "file-shelf"], music: true)
        #expect(fixture.runtime.dropPlugins.map(\.shortName) == ["Pocket"])
        #expect(fixture.runtime.routeDropPluginName(url: try url("https://example.com/article")) == "Pocket")
        #expect(fixture.runtime.routeTextDropPluginName("hello", to: fixture.id("file-shelf")) == "Pocket")
        #expect(fixture.runtime.routeDropPluginName(url: try url("https://example.com"), to: fixture.id("quick-notes")) == nil)
        #expect(AppCoordinator.shortName(of: try url("https://www.example.com/article?x=1")) == "example.com/article")
    }

    @Test("What the notch says after a drop")
    func toasts() {
        let song = TrackRecord(title: "Song", artist: "A", source: .youtube, urlString: "https://youtu.be/x")
        var added = AppCoordinator.IngestBatchResult(folder: "Inbox")
        added.added = [song]
        #expect(IngestToast(added, isIdle: true).title == "Now playing · saved to Inbox")
        #expect(!IngestToast(added, isIdle: true).offersPlay)
        #expect(IngestToast(added, isIdle: false).title == "Saved to Inbox")
        var again = AppCoordinator.IngestBatchResult(folder: "Inbox")
        again.duplicates = [song]
        let duplicate = IngestToast(again, isIdle: false)
        #expect(duplicate.title == "Already in your library" && duplicate.kind == .duplicate && duplicate.offersPlay)
        var link = AppCoordinator.IngestBatchResult(folder: "Inbox")
        link.routed = [("Pocket", "example.com/article")]
        #expect(IngestToast(link, isIdle: true).title == "Saved to Pocket")
        #expect(IngestToast(link, isIdle: true).subtitle == "example.com/article")
        added.routed = link.routed
        #expect(IngestToast(added, isIdle: false).title == "Saved 1 song to Inbox")
        #expect(IngestToast(added, isIdle: false).subtitle == "1 saved to Pocket")
        #expect(IngestToast(.init(folder: "Inbox"), isIdle: false).kind == .error)
    }

    // MARK: Closed notch and Overview

    @Test("Only something live takes the place of the music bars, whatever is pinned")
    func liveSlot() throws {
        let fixture = try HUDFixture(plugins: ["focus-timer", "habit-tracker", "quick-notes", "file-shelf", "world-clock"])
        fixture.runtime.host.pinnedRightPluginId = fixture.id("habit-tracker")
        defer { fixture.runtime.host.pinnedRightPluginId = nil }
        #expect(fixture.runtime.host.liveRender() == nil)
        fixture.act("focus-timer", "toggle")
        #expect(NotchAuraStyle.textValue(of: fixture.runtime.host.liveRender()?.right)?.contains(":") == true)
        fixture.act("focus-timer", "reset")
    }

    @Test("Agents count as live only while one is working")
    func liveAgents() throws {
        let fixture = try HUDFixture(plugins: ["agent-monitor"])
        #expect(fixture.runtime.host.liveRender() != nil)
        _ = fixture.runtime.host.dispatchProcessSnapshot([
            RunningProcessInfo(pid: 102, name: "codex", command: "codex", cpu: 0, cwd: "~/Projects/website")
        ])
        #expect(fixture.runtime.host.collapsedRender(for: fixture.id("agent-monitor")) != nil)
        #expect(fixture.runtime.host.liveRender() == nil)
    }

    @Test("Notes and Clock say something useful, and the header doesn't repeat the card")
    func summaries() throws {
        let fixture = try HUDFixture(plugins: ["quick-notes", "world-clock"], music: false)
        let host = fixture.runtime.host
        let notes = try #require(host.collapsedRender(for: fixture.id("quick-notes")))
        #expect(notes.summary == "Launch checklist" && notes.right == nil)
        let clock = try #require(host.collapsedRender(for: fixture.id("world-clock")))
        let time = try #require(NotchAuraStyle.textValue(of: clock.right))
        #expect(clock.summary == "New York \(time)")
        #expect(NotchAuraStyle.shows(time, in: host.renderCard(pluginId: fixture.id("world-clock"))))
    }

    @Test("Every Pocket item can be reached with the arrow keys")
    func pocketKeys() throws {
        let items = (1...9).map { #"{"id":"i\#($0)","kind":"text","title":"Item \#($0)"}"# }.joined(separator: ",")
        let rig = try PluginRig("file-shelf", stored: ["items": "[\(items)]"])
        #expect(rig.page.contains("\"columns\":3") && rig.page.contains("Item 9"))
        for _ in 1...9 { rig.plugin.dispatchKey("arrowRight") }
        #expect(rig.js("ctx.state.selectedId") == "\"i9\"")
    }

    // MARK: Typing

    @Test("The notch stays open while typing, and closes once the text is gone")
    func typing() async throws {
        let state = NotchWindowState()
        let controller = NotchPanelController(windowState: state)
        controller.panel = KeyNotchPanel(
            contentRect: NSRect(x: 0, y: 0, width: 470, height: 310), styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false
        )
        controller.showNotchPanel(rootView: Color.clear)
        let panel = try #require(controller.panel)
        defer { panel.orderOut(nil) }
        let editor = NSTextView(frame: NSRect(x: 0, y: 0, width: 100, height: 20))
        panel.contentView?.addSubview(editor)
        state.isExpanded = true
        panel.makeFirstResponder(editor)
        editor.string = "left from last time"
        #expect(!controller.isTyping)
        editor.insertText("a", replacementRange: NSRange(location: 0, length: 0))
        #expect(controller.hasTyped)
        controller.handleHoverChanged(false)
        try await Task.sleep(for: .milliseconds(1200))
        #expect(state.isExpanded)
        editor.string = ""
        try await Task.sleep(for: .milliseconds(2200))
        #expect(!state.isExpanded)
    }
}
