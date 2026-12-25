import Foundation
import Testing
@testable import NotchThing

/// Regressions for the plugin review of 25 December 2026.
@Suite("PluginFixes")
struct PluginFixesTests {
    private static let day: Double = 86_400

    /// Noon today, so moving the clock a few hours never crosses midnight.
    private static var noon: Date { Calendar.current.startOfDay(for: Date()).addingTimeInterval(12 * 3600) }

    private static func key(_ offset: Int) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: noon.addingTimeInterval(day * Double(offset)))
    }

    // MARK: Focus

    @Test("Focus: a finished timer shows Done, counts once, and offers a break that isn't counted")
    func focusFinish() throws {
        let rig = try PluginRig("focus-timer", now: Self.noon)
        rig.act("toggle")
        rig.wait(1500)
        #expect(rig.alerts.count == 1)
        #expect(rig.page.contains("Done") && rig.page.contains("25 min · 1 today"))
        #expect(rig.closed.isEmpty)
        rig.act("break")
        #expect(rig.closed.contains("5:00"))
        rig.wait(300)
        #expect(rig.alerts.map(\.title) == ["Focus Complete", "Break Over"])
        #expect(rig.page.contains("1 today"))
        rig.act("again")
        #expect(rig.closed.contains("25:00"))
    }

    @Test("Focus: Start on a finished timer starts a new session instead of finishing again")
    func focusStartAtZero() throws {
        let rig = try PluginRig("focus-timer", now: Self.noon)
        rig.act("toggle")
        rig.wait(1500)
        rig.act("toggle")
        rig.wait(1)
        #expect(rig.alerts.count == 1)
        #expect(rig.closed.contains("24:59"))
    }

    @Test("Focus: a length can't be tapped once the timer has started, even after +5 while paused")
    func focusPresetIsSafe() throws {
        let rig = try PluginRig("focus-timer", now: Self.noon)
        #expect(rig.page.contains("preset_45") && rig.page.contains("Ready"))
        rig.act("toggle")
        rig.wait(60)
        rig.act("preset_45")
        #expect(rig.closed.contains("24:00"))
        rig.act("toggle")
        rig.act("add_5m")
        #expect(rig.closed.contains("29:00"))
        #expect(rig.page.contains("Paused") && !rig.page.contains("preset_45") && !rig.page.contains("Ends at"))
        rig.act("preset_45")
        #expect(rig.closed.contains("29:00"))
    }

    @Test("Focus: running, paused and finished timers survive a restart")
    func focusRestart() throws {
        let running = try PluginRig("focus-timer", now: Self.noon)
        running.act("toggle")
        let resumed = try PluginRig("focus-timer", store: running.store, now: Self.noon.addingTimeInterval(600))
        #expect(resumed.closed.contains("15:00"))
        resumed.event("system:sleep")
        #expect(resumed.closed.contains("pause.fill"))
        let paused = try PluginRig("focus-timer", store: running.store, now: Self.noon.addingTimeInterval(5000))
        #expect(paused.closed.contains("15:00"))
        paused.act("toggle")
        let late = try PluginRig("focus-timer", store: running.store, now: Self.noon.addingTimeInterval(9000))
        #expect(late.page.contains("Done") && late.page.contains("1 today"))
        let tomorrow = try PluginRig("focus-timer", store: running.store, now: Self.noon.addingTimeInterval(Self.day))
        #expect(tomorrow.page.contains("Ready"))
    }

    // MARK: Notes

    private static let notes = #"__reply.list = { ok: true, notes: [1,2,3,4,5,6].map(function (i) { return { id: "n" + i, title: "Note " + i, snippet: "first line", text: "Note " + i + "\nfirst line\nsecond line", timeLabel: "1h" }; }) };"#

    @Test("Notes: a failed save keeps the text, survives a resync, and Retry saves it")
    func notesFailedSave() throws {
        let rig = try PluginRig("quick-notes", setup: Self.notes + #"__reply.create = { ok: false, error: "boom" };"#)
        rig.act("draft_change", #"{"value":"Call Sam"}"#)
        rig.act("add_note")
        #expect(rig.js("ctx.state.draft") == #""Call Sam""#)
        rig.wait(60)
        rig.event("hud:open")
        #expect(rig.page.contains("Your note is still here."))
        rig.plugin.dispatchDrop(PluginDropPayload(kind: .text, value: "Dropped text", fileName: nil))
        #expect(rig.js("ctx.state.draft") == #""Call Sam Dropped text""#)
        rig.act("draft_change", #"{"value":"Call Sam at 3"}"#)
        rig.js(#"__reply.create = { ok: true }; __calls = []"#)
        rig.act("retry_save")
        #expect(rig.js("__calls[0]").contains("Call Sam at 3"))
        #expect(rig.js("ctx.state.draft") == #""""#)
        #expect(!rig.page.contains("still here"))
        rig.js(#"__reply.create = { ok: false }"#)
        rig.act("add_note", #"{"value":"Never mind"}"#)
        #expect(rig.page.contains("still here"))
        rig.act("draft_change", #"{"value":""}"#)
        #expect(!rig.page.contains("still here"))
    }

    @Test("Notes: typing more while a note saves keeps the new text, and a double press saves once")
    func notesTypingWhileSaving() throws {
        let rig = try PluginRig("quick-notes", setup: Self.notes)
        rig.js(#"ctx.setState({ draft: "One" }); def = globalThis.__notchthingPlugin; def.onAction("add_note", null, ctx); def.onAction("add_note", null, ctx); def.onAction("draft_change", { value: "One two" }, ctx)"#)
        #expect(rig.js(#"__calls.filter(function (c) { return c.indexOf("create") === 0; }).length"#) == "1")
        #expect(rig.js("ctx.state.draft") == #""One two""#)
    }

    @Test("Notes: delete waits, can be undone, and is the only time the real note is removed")
    func notesDelete() throws {
        let deletes = #"__calls.filter(function (c) { return c.indexOf("delete") === 0; }).join()"#
        let rig = try PluginRig("quick-notes", setup: Self.notes)
        rig.act("delete_note", #"{"id":"n1"}"#)
        rig.act("delete_note", #"{"id":"n2"}"#)
        rig.act("refresh_notes")
        #expect(rig.page.contains("undo_delete"))
        rig.act("undo_delete", #"{"id":"n1"}"#)
        rig.wait(3)
        #expect(rig.js(deletes) == #""""#)
        rig.wait(4)
        #expect(rig.js(deletes).contains("n2") && !rig.js(deletes).contains("n1"))
        #expect(rig.page.contains("Note 1") && !rig.page.contains("Note 2"))
        rig.act("refresh_notes") // Notes may still list it for a moment
        #expect(!rig.page.contains("Note 2"))
    }

    @Test("Notes: a delete that fails brings the note back and says so")
    func notesDeleteFails() throws {
        let rig = try PluginRig("quick-notes", setup: Self.notes + "__reply.delete = { ok: false };")
        rig.act("delete_note", #"{"id":"n1"}"#)
        rig.wait(7)
        #expect(rig.js("ctx.state.notes.length") == "6")
        #expect(rig.page.contains("Couldn't delete"))
    }

    @Test("Notes: copies the whole note, shows loading, and makes no claim about how many there are")
    func notesCopyAndLoading() throws {
        let rig = try PluginRig("quick-notes", setup: Self.notes)
        rig.act("copy_note", #"{"index":0}"#)
        #expect(rig.js("__clip[0]").contains("second line"))
        #expect(!rig.closed.contains("6") && rig.closed.contains("note.text"))
        let slow = try PluginRig("quick-notes", setup: "__ntNotesAsync = function () {};")
        #expect(slow.page.contains("Loading notes") && !slow.page.contains("No notes yet"))
    }

    @Test("Notes: the app sends each note's full text")
    func notesParsing() throws {
        let record = ["id1", "Title", "Title\nfirst\n\nsecond\n", "Notes", "120"].joined(separator: "\u{1F}") + "\u{1E}"
        let note = try #require(AppleNotesBridge.parseRecords(record).first)
        #expect(note["text"] == "Title\nfirst\n\nsecond")
        #expect(note["snippet"] == "first" && note["timeLabel"] == "2m")
    }

    // MARK: Pocket

    private static func pocket(_ count: Int, pinned: Int = 1) -> [String: String] {
        let rows = (0..<count).map { #"{"id":"i\#($0)","kind":"text","title":"item \#($0)","pinned":\#($0 < pinned)}"# }
        return ["items": "[\(rows.joined(separator: ","))]"]
    }
    private static let ids = "ctx.state.items.map(function (x) { return x.id; }).join()"

    @Test("Pocket: keys only act on an item with the ring, and only on ones that are drawn")
    func pocketKeys() throws {
        let rig = try PluginRig("file-shelf", stored: Self.pocket(9))
        for key in ["delete", "space", "enter"] { #expect(!rig.plugin.dispatchKey(key)) }
        #expect(rig.js("ctx.state.items.length") == "9")
        rig.plugin.dispatchKey("arrowLeft")
        #expect(rig.js("ctx.state.selectedId") == #""i8""#)
        rig.plugin.dispatchKey("arrowRight")
        #expect(rig.js("ctx.state.selectedId") == #""i0""#)
        #expect(rig.page.contains(#""selected":true"#))
        rig.event("clipboard:change", #"{"text":"something new"}"#)
        #expect(rig.js("ctx.state.selectedId") == #""i0""#)
        rig.plugin.dispatchKey("delete")
        #expect(!rig.js(Self.ids).contains("i0"))
        rig.event("hud:open")
        #expect(!rig.plugin.dispatchKey("delete"))
    }

    @Test("Pocket: Undo restores deleted and cleared items in place and keeps newer copies")
    func pocketUndo() throws {
        let rig = try PluginRig("file-shelf", stored: Self.pocket(5))
        rig.act("remove_file", #"{"index":2}"#)
        rig.act("clear_all")
        #expect(rig.js(Self.ids) == #""i0""#)
        #expect(rig.page.contains("4 removed") && !rig.page.contains("clear_all"))
        rig.event("clipboard:change", #"{"text":"newer"}"#)
        rig.act("undo_remove")
        #expect(rig.js("ctx.state.items.length") == "6")
        #expect(rig.js(Self.ids).hasPrefix(#""i0,"#) && rig.js(Self.ids).contains("i1,i2,i3"))
        rig.act("clear_all")
        rig.wait(9)
        #expect(!rig.page.contains("undo_remove") && !rig.page.contains("clear_all"))
    }

    @Test("Pocket: search says when nothing matches and can always be closed")
    func pocketSearch() throws {
        let rig = try PluginRig("file-shelf", stored: Self.pocket(5))
        rig.act("toggle_search")
        rig.act("query_change", #"{"value":"zzz"}"#)
        #expect(rig.page.contains("Nothing matches") && !rig.page.contains("Drop files"))
        rig.act("query_change", #"{"value":"item 3"}"#)
        rig.act("remove_file", #"{"index":0}"#)
        #expect(rig.js(Self.ids) == #""i0,i1,i2,i4""#)
        #expect(rig.page.contains("toggle_search"))
    }

    @Test("Pocket: Space previews text, Copied fades, copying again keeps the pin, one file is one file")
    func pocketSmallThings() throws {
        let rig = try PluginRig("file-shelf", stored: Self.pocket(2))
        rig.plugin.dispatchKey("arrowRight")
        rig.plugin.dispatchKey("space")
        #expect(rig.page.contains("close_preview") && rig.page.contains("item 0"))
        rig.plugin.dispatchKey("space")
        #expect(!rig.page.contains("close_preview"))
        rig.act("activate_item", #"{"index":0}"#)
        #expect(rig.page.contains(#""copied":true"#))
        rig.event("clipboard:change", #"{"text":"item 0"}"#)
        #expect(rig.js("ctx.state.items[0].pinned") == "true" && rig.js("ctx.state.items.length") == "2")
        rig.wait(2)
        #expect(!rig.page.contains(#""copied":true"#))
        let file = try PluginRig("file-shelf", stored: ["items": #"[{"id":"f","kind":"file","title":"a.txt","path":"/a.txt"}]"#])
        #expect(file.closed.contains("1 file") && !file.closed.contains("1 files"))
    }

    @Test("Pocket: pausing ignores copies, survives a restart and ends by itself")
    func pocketPause() throws {
        let rig = try PluginRig("file-shelf", now: Self.noon, stored: Self.pocket(1))
        rig.act("toggle_pause")
        rig.event("clipboard:change", #"{"text":"secret"}"#)
        #expect(rig.js("ctx.state.items.length") == "1")
        #expect(rig.page.contains("Not saving copies until 12:30"))
        let again = try PluginRig("file-shelf", store: rig.store, now: Self.noon.addingTimeInterval(60))
        again.event("clipboard:change", #"{"text":"secret"}"#)
        #expect(again.js("ctx.state.items.length") == "1")
        again.wait(1800)
        again.event("clipboard:change", #"{"text":"fine"}"#)
        #expect(again.js("ctx.state.items.length") == "2" && !again.page.contains("Not saving"))
    }

    // MARK: Habits

    private static func habits(_ rows: String) -> [String: String] { ["habits": "[\(rows)]"] }
    private static let two = #"{"id":"read","name":"Read","color":"green","history":{}},{"id":"water","name":"Water","color":"blue","history":{}}"#
    private static let ticked = "ctx.state.habits.filter(function (h) { return Object.keys(h.history).length; }).map(function (h) { return h.id; }).join()"

    @Test("Habits: deleting every habit sticks, and the start page adds one")
    func habitsEmpty() throws {
        let rig = try PluginRig("habit-tracker", now: Self.noon, stored: Self.habits(""))
        #expect(rig.page.contains("Pick your first habit"))
        #expect(rig.closed.isEmpty)
        rig.act("add_starter", #"{"index":1}"#)
        let again = try PluginRig("habit-tracker", store: rig.store, now: Self.noon)
        #expect(again.js("ctx.state.habits.map(function (h) { return h.name; }).join()") == #""Run""#)
    }

    @Test("Habits: Space ticks the open habit, and nothing in a list")
    func habitsSpace() throws {
        let rig = try PluginRig("habit-tracker", now: Self.noon, stored: Self.habits(Self.two))
        rig.act("open_detail", #"{"id":"water"}"#)
        rig.plugin.dispatchKey("space")
        #expect(rig.js(Self.ticked) == #""water""#)
        rig.act("set_mode", #"{"mode":"list"}"#)
        #expect(!rig.plugin.dispatchKey("space"))
    }

    @Test("Habits: yesterday can be ticked, and an agent must name the habit")
    func habitsYesterdayAndAgent() throws {
        let rig = try PluginRig("habit-tracker", now: Self.noon, stored: Self.habits(Self.two))
        rig.act("toggle_habit", #"{"id":"water","offset":-1}"#)
        #expect(rig.js("Object.keys(ctx.state.habits[1].history).join()") == "\"\(Self.key(-1))\"")
        #expect(rig.plugin.dispatchMCP(toolName: "log_habit", argsJSON: "{}").contains(#""ok":false"#))
        #expect(rig.js(Self.ticked) == #""water""#)
    }

    @Test("Habits: the score counts only days since the habit began, and today is never missed")
    func habitsScore() throws {
        let history = #"{"\#(Self.key(-3))":1,"\#(Self.key(-1))":1}"#
        let rig = try PluginRig("habit-tracker", now: Self.noon, stored: Self.habits(#"{"id":"a","name":"A","color":"green","history":\#(history)},{"id":"b","name":"B","color":"green","history":{}}"#))
        rig.act("open_detail", #"{"id":"a"}"#)
        #expect(rig.page.contains("67% (4d)"))
        #expect(rig.page.contains("Not done yet") && rig.page.contains("Not started"))
        #expect(rig.page.components(separatedBy: "Missed").count == 2) // the one day in between
        rig.act("open_detail", #"{"id":"b"}"#)
        #expect(rig.page.contains("New") && !rig.page.contains("Missed"))
    }

    @Test("Habits: a new habit gets the picked icon and color")
    func habitsPickers() throws {
        let rig = try PluginRig("habit-tracker", now: Self.noon, stored: Self.habits(Self.two))
        rig.act("toggle_add")
        rig.act("pick_icon", #"{"icon":"flame.fill"}"#)
        rig.act("pick_color", #"{"color":"red"}"#)
        rig.act("add_habit", #"{"value":"Stretch"}"#)
        #expect(rig.js("var h = ctx.state.habits[2]; [h.name, h.icon, h.color].join()") == #""Stretch,flame.fill,red""#)
    }

    // MARK: Clock

    @Test("Clock: offsets, days and the slider agree with the system's own time zones")
    func clock() throws {
        let zones = ["America/New_York", "Asia/Kathmandu", "Pacific/Kiritimati", "Pacific/Pago_Pago"]
        let keys = ["primaryZone", "secondaryZone", "thirdZone", "fourthZone"]
        let prefs = Dictionary(uniqueKeysWithValues: zip(keys, zones.map { AnyCodableValue.string($0) }))
        let rig = try PluginRig("world-clock", now: Self.noon, prefs: prefs)
        rig.act("shift", #"{"value":5.4}"#)
        #expect(rig.js("ctx.state.shift") == "5.5")
        let at = Self.noon.addingTimeInterval(5.5 * 3600)
        for zone in zones {
            let tz = try #require(TimeZone(identifier: zone))
            var there = Calendar(identifier: .gregorian)
            there.timeZone = tz
            let clock = there.dateComponents([.year, .month, .day, .hour, .minute], from: at)
            let hour = clock.hour ?? 0
            let time = "\(hour % 12 == 0 ? 12 : hour % 12):" + String(format: "%02d", clock.minute ?? 0) + (hour < 12 ? " AM" : " PM")
            let minutes = (tz.secondsFromGMT(for: at) - TimeZone.current.secondsFromGMT(for: at)) / 60
            var utc = Calendar(identifier: .gregorian)
            utc.timeZone = .gmt
            let today = Calendar.current.dateComponents([.year, .month, .day], from: Self.noon)
            let days = utc.dateComponents([.day], from: try #require(utc.date(from: today)),
                                          to: try #require(utc.date(from: DateComponents(year: clock.year, month: clock.month, day: clock.day)))).day
            let read = rig.js("var c = readCity(\"\(zone)\", ctx.state, ctx.state.shift); [c.time, c.offset, c.day]")
            #expect(read.contains("\"\(time)\""), "\(zone) \(read)")
            #expect(read.contains(days == 1 ? "Tomorrow" : days == -1 ? "Yesterday" : #","""#), "\(zone) \(read)")
            if minutes % 60 != 0 { #expect(read.contains("\(abs(minutes) % 60)m"), "\(zone) \(read)") }
        }
        rig.event("hud:open")
        #expect(rig.js("ctx.state.shift") == "0")
    }

    @Test("Clock: skips repeats and None, and every city in the list is one this Mac knows")
    func clockCities() throws {
        let rig = try PluginRig("world-clock", prefs: ["secondaryZone": .string("America/New_York"), "thirdZone": .string("Europe/London")])
        #expect(rig.js("ctx.state.zones.join()") == #""America/New_York,Europe/London""#)
        let options = try #require(rig.plugin.manifest.preferences?.first { $0.key == "fourthZone" }?.options)
        #expect(options.count > 80 && options.first == "none")
        for zone in options.dropFirst() { #expect(TimeZone(identifier: zone) != nil, "\(zone)") }
    }

    // MARK: Agents

    @Test("Agents: a finished agent leaves the closed notch once seen, and never hides a running one")
    func agentsFinished() throws {
        let rig = try PluginRig("agent-monitor")
        _ = rig.plugin.dispatchMCP(toolName: "update_status", argsJSON: #"{"agent":"Codex","message":"Building"}"#)
        _ = rig.plugin.dispatchMCP(toolName: "update_status", argsJSON: #"{"agent":"Cursor","message":"Tests pass","done":true}"#)
        #expect(rig.closed.contains("Codex"))
        _ = rig.plugin.dispatchMCP(toolName: "update_status", argsJSON: #"{"agent":"Codex","message":"Built","done":true}"#)
        #expect(!rig.closed.isEmpty)
        rig.event("hud:open")
        #expect(rig.closed.isEmpty)
        #expect(rig.page.contains("Tests pass"))
        rig.wait(700)
        rig.event("hud:open")
        #expect(!rig.page.contains("Tests pass"))
    }

    @Test("Agents: the row shows the tightest live limit, and 90% alerts once until it resets")
    func agentsLimits() throws {
        let rig = try PluginRig("agent-monitor", now: Self.noon)
        func usage(_ weekly: Int) -> String {
            let t = Self.noon.timeIntervalSince1970 * 1000
            return #"[{"id":"claude","brand":"claude","agent":"Claude Code","limits":[{"label":"5-hour","percentUsed":99,"resetsAt":\#(t - 1000)},{"label":"Weekly","percentUsed":\#(weekly),"resetsAt":\#(t + 86_400_000)}]}]"#
        }
        rig.event("usage", usage(78))
        #expect(rig.page.contains("Weekly 78%") && !rig.page.contains("5-hour 99%"))
        #expect(rig.alerts.isEmpty)
        rig.event("usage", usage(92))
        rig.event("usage", usage(95))
        #expect(rig.alerts.count == 1)
        let again = try PluginRig("agent-monitor", store: rig.store, now: Self.noon.addingTimeInterval(60))
        again.event("usage", usage(96))
        #expect(again.alerts.isEmpty)
        rig.act("toggle_expand", #"{"id":"Claude Code"}"#)
        #expect(rig.page.contains("resets in") && !rig.plugin.isFaulted)
    }
}
