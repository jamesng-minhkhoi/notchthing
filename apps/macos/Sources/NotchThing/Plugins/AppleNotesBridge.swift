import Foundation
import JavaScriptCore

public struct AppleNoteItem: Codable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let snippet: String
    public let text: String
    public let folder: String
    public let timeLabel: String
}

/// Safe, injection-free AppleScript bridge to macOS `Notes.app` (all args passed via `on run argv`).
public enum AppleNotesBridge {
    private nonisolated static let fieldSep = "\u{001F}"
    private nonisolated static let recordSep = "\u{001E}"

    public nonisolated static func listNotes(folder: String?, limit: Int) -> String {
        let cap = max(1, min(20, limit))
        let script = """
        on run argv
            set targetFolder to item 1 of argv
            set maxCount to (item 2 of argv) as integer
            set fSep to character id 31
            set rSep to character id 30
            tell application "Notes"
                if targetFolder is not "" then
                    set noteList to notes of folder targetFolder
                else
                    set noteList to notes
                end if
                set outText to ""
                set totalCount to count of noteList
                if totalCount > maxCount then set totalCount to maxCount
                repeat with i from 1 to totalCount
                    set n to item i of noteList
                    set nId to id of n
                    set nTitle to name of n
                    set nPlain to plaintext of n
                    set nDate to modification date of n
                    set ageSec to round ((current date) - nDate)
                    set cName to ""
                    try
                        set cName to name of container of n
                    end try
                    set outText to outText & nId & fSep & nTitle & fSep & nPlain & fSep & cName & fSep & (ageSec as string) & rSep
                end repeat
                return outText
            end tell
        end run
        """
        let res = runOSAScript(script, args: [folder ?? "", String(cap)])
        if !res.ok { return errorJSON(res.error, needsPermission: res.needsPermission) }
        let items = parseRecords(res.output)
        return encodeJSON(["ok": true, "notes": items])
    }

    public nonisolated static func createNote(title: String, body: String?, folder: String?) -> String {
        let html = buildHTML(title: title, body: body)
        let script = """
        on run argv
            set targetFolder to item 1 of argv
            set htmlBody to item 2 of argv
            tell application "Notes"
                if targetFolder is not "" then
                    set newNote to make new note at folder targetFolder with properties {body:htmlBody}
                else
                    set newNote to make new note at default account's folder "Notes" with properties {body:htmlBody}
                end if
                return id of newNote
            end tell
        end run
        """
        let res = runOSAScript(script, args: [folder ?? "", html])
        if !res.ok { return errorJSON(res.error, needsPermission: res.needsPermission) }
        return encodeJSON(["ok": true, "id": res.output.trimmingCharacters(in: .whitespacesAndNewlines)])
    }

    public nonisolated static func openNote(id: String) -> String {
        let script = """
        on run argv
            set targetId to item 1 of argv
            tell application "Notes"
                activate
                show note id targetId
            end tell
        end run
        """
        let res = runOSAScript(script, args: [id])
        return res.ok ? #"{"ok":true}"# : errorJSON(res.error, needsPermission: res.needsPermission)
    }

    public nonisolated static func deleteNote(id: String) -> String {
        let script = """
        on run argv
            set targetId to item 1 of argv
            tell application "Notes"
                delete note id targetId
            end tell
        end run
        """
        let res = runOSAScript(script, args: [id])
        return res.ok ? #"{"ok":true}"# : errorJSON(res.error, needsPermission: res.needsPermission)
    }

    private nonisolated static func buildHTML(title: String, body: String?) -> String {
        func esc(_ s: String) -> String {
            s.replacingOccurrences(of: "&", with: "&amp;")
                .replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
        }
        let cleanTitle = esc(title.trimmingCharacters(in: .whitespacesAndNewlines))
        let cleanBody = (body ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if cleanBody.isEmpty {
            return "<div><b>\(cleanTitle)</b></div>"
        }
        let bodyHTML = cleanBody.split(separator: "\n", omittingEmptySubsequences: false)
            .map { "<div>\(esc(String($0)))</div>" }
            .joined()
        return "<div><b>\(cleanTitle)</b></div>\(bodyHTML)"
    }

    nonisolated static func parseRecords(_ raw: String) -> [[String: String]] {
        raw.split(separator: Character(recordSep), omittingEmptySubsequences: true).compactMap { rec in
            let cols = rec.split(separator: Character(fieldSep), omittingEmptySubsequences: false).map(String.init)
            guard cols.count >= 3 else { return nil }
            let title = cols[1].trimmingCharacters(in: .whitespacesAndNewlines)
            let plainLines = cols[2]
                .split(separator: "\n", omittingEmptySubsequences: true)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            let snippet = plainLines.dropFirst().first ?? ""
            let folder = cols.count >= 4 ? cols[3] : "Notes"
            let dateRaw = cols.count >= 5 ? cols[4] : ""
            return [
                "id": cols[0],
                "title": title.isEmpty ? "Untitled" : title,
                "snippet": snippet,
                "text": cols[2].trimmingCharacters(in: .whitespacesAndNewlines),
                "folder": folder,
                "timeLabel": shortTime(from: dateRaw)
            ]
        }
    }

    private final class PipeDataBox: @unchecked Sendable {
        nonisolated(unsafe) var data = Data()
    }

    private nonisolated static func shortTime(from raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let numeric = Double(trimmed) {
            return formatRelativeAge(max(0, Int(numeric)))
        }
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateStyle = .full
        df.timeStyle = .medium
        guard let date = df.date(from: raw) else { return "" }
        return formatRelativeAge(max(0, Int(Date().timeIntervalSince(date))))
    }

    private nonisolated static func formatRelativeAge(_ secs: Int) -> String {
        if secs < 60 { return "now" }
        if secs < 3600 { return "\(secs / 60)m" }
        if secs < 86400 { return "\(secs / 3600)h" }
        return "\(secs / 86400)d"
    }

    private nonisolated static func runOSAScript(_ source: String, args: [String]) -> (ok: Bool, output: String, error: String, needsPermission: Bool) {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        proc.arguments = ["-"] + args
        let inPipe = Pipe()
        let outPipe = Pipe()
        let errPipe = Pipe()
        proc.standardInput = inPipe
        proc.standardOutput = outPipe
        proc.standardError = errPipe

        do {
            try proc.run()
            if let data = source.data(using: .utf8) {
                inPipe.fileHandleForWriting.write(data)
            }
            inPipe.fileHandleForWriting.closeFile()

            let errBox = PipeDataBox()
            let group = DispatchGroup()
            group.enter()
            DispatchQueue.global(qos: .userInitiated).async {
                errBox.data = errPipe.fileHandleForReading.readDataToEndOfFile()
                group.leave()
            }
            let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
            group.wait()
            proc.waitUntilExit()

            let out = String(data: outData, encoding: .utf8) ?? ""
            let err = String(data: errBox.data, encoding: .utf8) ?? ""
            if proc.terminationStatus == 0 {
                return (true, out, "", false)
            }
            let needsPerm = err.contains("-1743") || err.localizedCaseInsensitiveContains("not authorized")
            return (false, "", err.trimmingCharacters(in: .whitespacesAndNewlines), needsPerm)
        } catch {
            return (false, "", error.localizedDescription, false)
        }
    }

    private nonisolated static func errorJSON(_ message: String, needsPermission: Bool) -> String {
        encodeJSON(["ok": false, "error": message, "needsPermission": needsPermission])
    }

    private nonisolated static func encodeJSON(_ dict: [String: Any]) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: dict),
              let str = String(data: data, encoding: .utf8) else {
            return #"{"ok":false,"error":"Encoding failed"}"#
        }
        return str
    }
}

public struct NotesCapabilityProvider: PluginCapabilityProvider {
    public init() {}

    public func install(
        into context: JSContext,
        manifest: PluginManifest,
        permissionStore: PluginPermissionStore,
        storageStore: PluginStorageStore,
        onLog: @escaping (PluginLogEntry) -> Void
    ) {
        let pluginId = manifest.id
        let notesAsyncFn: @convention(block) (Int, String, String) -> Void = { [weak context] reqId, op, payloadJSON in
            guard permissionStore.isAllowed(pluginId: pluginId, permission: .notes) else {
                Self.resolveNotes(in: context, reqId: reqId, payloadJSON: #"{"ok":false,"error":"Permission 'notes' denied"}"#)
                return
            }
            let args = (payloadJSON.data(using: .utf8).flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]) ?? [:]
            let folder = args["folder"] as? String
            let limit = args["limit"] as? Int ?? 6
            let title = args["title"] as? String ?? ""
            let body = args["body"] as? String
            let noteId = args["id"] as? String ?? ""
            Task {
                let resultJSON = await Task.detached(priority: .userInitiated) {
                    switch op {
                    case "list":
                        return AppleNotesBridge.listNotes(folder: folder, limit: limit)
                    case "create":
                        return AppleNotesBridge.createNote(title: title, body: body, folder: folder)
                    case "open":
                        return AppleNotesBridge.openNote(id: noteId)
                    case "delete":
                        return AppleNotesBridge.deleteNote(id: noteId)
                    default:
                        return #"{"ok":false,"error":"Unknown notes operation"}"#
                    }
                }.value
                Self.resolveNotes(in: context, reqId: reqId, payloadJSON: resultJSON)
            }
        }
        context.setObject(notesAsyncFn, forKeyedSubscript: "__ntNotesAsync" as NSString)
    }

    public func teardown(from context: JSContext) {
        context.setObject(nil, forKeyedSubscript: "__ntNotesAsync" as NSString)
    }

    private static func resolveNotes(in context: JSContext?, reqId: Int, payloadJSON: String) {
        guard let context,
              let encoded = try? JSONEncoder().encode(payloadJSON),
              let jsString = String(data: encoded, encoding: .utf8) else { return }
        _ = context.evaluateScript("__ntResolveNotes(\(reqId), \(jsString))")
    }
}
