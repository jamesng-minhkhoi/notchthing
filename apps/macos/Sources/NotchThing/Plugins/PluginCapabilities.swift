import AppKit
import ApplicationServices
import Foundation
import JavaScriptCore

/// Open/Closed capability provider injected into a plugin's isolated `JSContext`.
public protocol PluginCapabilityProvider {
    func install(
        into context: JSContext,
        manifest: PluginManifest,
        permissionStore: PluginPermissionStore,
        storageStore: PluginStorageStore,
        onLog: @escaping (PluginLogEntry) -> Void
    )
    func teardown(from context: JSContext)
}

public struct StorageCapabilityProvider: PluginCapabilityProvider {
    public init() {}

    public func install(
        into context: JSContext,
        manifest: PluginManifest,
        permissionStore: PluginPermissionStore,
        storageStore: PluginStorageStore,
        onLog: @escaping (PluginLogEntry) -> Void
    ) {
        let pluginId = manifest.id
        let specs = manifest.preferences ?? []

        let getFn: @convention(block) (String) -> String = { key in
            guard let val = storageStore.getValue(pluginId: pluginId, key: key),
                  let data = try? JSONEncoder().encode(val),
                  let json = String(data: data, encoding: .utf8) else {
                return "null"
            }
            return json
        }
        let setFn: @convention(block) (String, String) -> Void = { key, rawJSON in
            guard let data = rawJSON.data(using: .utf8),
                  let val = try? JSONDecoder().decode(AnyCodableValue.self, from: data) else { return }
            storageStore.setValue(pluginId: pluginId, key: key, value: val)
        }
        let delFn: @convention(block) (String) -> Void = { key in
            storageStore.deleteValue(pluginId: pluginId, key: key)
        }
        let prefsFn: @convention(block) () -> String = {
            let prefs = storageStore.allPreferences(pluginId: pluginId, specs: specs)
            guard let data = try? JSONEncoder().encode(prefs),
                  let json = String(data: data, encoding: .utf8) else { return "{}" }
            return json
        }

        context.setObject(getFn, forKeyedSubscript: "__ntStorageGet" as NSString)
        context.setObject(setFn, forKeyedSubscript: "__ntStorageSet" as NSString)
        context.setObject(delFn, forKeyedSubscript: "__ntStorageDelete" as NSString)
        context.setObject(prefsFn, forKeyedSubscript: "__ntGetPrefs" as NSString)
    }

    public func teardown(from context: JSContext) {
        context.setObject(nil, forKeyedSubscript: "__ntStorageGet" as NSString)
        context.setObject(nil, forKeyedSubscript: "__ntStorageSet" as NSString)
        context.setObject(nil, forKeyedSubscript: "__ntStorageDelete" as NSString)
        context.setObject(nil, forKeyedSubscript: "__ntGetPrefs" as NSString)
    }
}

public struct ClipboardCapabilityProvider: PluginCapabilityProvider {
    public init() {}

    public func install(
        into context: JSContext,
        manifest: PluginManifest,
        permissionStore: PluginPermissionStore,
        storageStore: PluginStorageStore,
        onLog: @escaping (PluginLogEntry) -> Void
    ) {
        let pluginId = manifest.id
        let readFn: @convention(block) () -> String? = {
            guard permissionStore.isAllowed(pluginId: pluginId, permission: .clipboard) else { return nil }
            return NSPasteboard.general.string(forType: .string)
        }
        let writeFn: @convention(block) (String) -> Bool = { text in
            guard permissionStore.isAllowed(pluginId: pluginId, permission: .clipboard) else { return false }
            NSPasteboard.general.clearContents()
            return NSPasteboard.general.setString(text, forType: .string)
        }
        let pasteFn: @convention(block) (String) -> Bool = { text in
            guard permissionStore.isAllowed(pluginId: pluginId, permission: .clipboard),
                  JSContext.current()?.objectForKeyedSubscript("__ntInUserGesture")?.toBool() == true else {
                return false
            }
            NSPasteboard.general.clearContents()
            guard NSPasteboard.general.setString(text, forType: .string) else { return false }
            guard GlobalShortcutManager.mayPaste else { return false }
            let src = CGEventSource(stateID: .hidSystemState)
            guard let down = CGEvent(keyboardEventSource: src, virtualKey: 0x09, keyDown: true),
                  let up = CGEvent(keyboardEventSource: src, virtualKey: 0x09, keyDown: false) else {
                return false
            }
            down.flags = .maskCommand
            up.flags = .maskCommand
            down.post(tap: .cghidEventTap)
            up.post(tap: .cghidEventTap)
            return true
        }
        context.setObject(readFn, forKeyedSubscript: "__ntClipboardRead" as NSString)
        context.setObject(writeFn, forKeyedSubscript: "__ntClipboardWrite" as NSString)
        context.setObject(pasteFn, forKeyedSubscript: "__ntClipboardPaste" as NSString)
    }

    public func teardown(from context: JSContext) {
        context.setObject(nil, forKeyedSubscript: "__ntClipboardRead" as NSString)
        context.setObject(nil, forKeyedSubscript: "__ntClipboardWrite" as NSString)
        context.setObject(nil, forKeyedSubscript: "__ntClipboardPaste" as NSString)
    }
}

public struct OpenURLCapabilityProvider: PluginCapabilityProvider {
    public init() {}

    public func install(
        into context: JSContext,
        manifest: PluginManifest,
        permissionStore: PluginPermissionStore,
        storageStore: PluginStorageStore,
        onLog: @escaping (PluginLogEntry) -> Void
    ) {
        let pluginId = manifest.id
        let openFn: @convention(block) (String) -> Bool = { rawURL in
            guard permissionStore.isAllowed(pluginId: pluginId, permission: .network),
                  let url = URL(string: rawURL),
                  let scheme = url.scheme?.lowercased(),
                  scheme == "https" || scheme == "http" else {
                return false
            }
            return NSWorkspace.shared.open(url)
        }
        context.setObject(openFn, forKeyedSubscript: "__ntOpenURL" as NSString)
    }

    public func teardown(from context: JSContext) {
        context.setObject(nil, forKeyedSubscript: "__ntOpenURL" as NSString)
    }
}

public struct NetworkCapabilityProvider: PluginCapabilityProvider {
    private nonisolated static let maxResponseBytes = 2 * 1024 * 1024

    private final class RedirectGuardDelegate: NSObject, URLSessionTaskDelegate, Sendable {
        let allowedDomains: [String]
        init(allowedDomains: [String]) { self.allowedDomains = allowedDomains }

        nonisolated func urlSession(
            _ session: URLSession,
            task: URLSessionTask,
            willPerformHTTPRedirection response: HTTPURLResponse,
            newRequest request: URLRequest,
            completionHandler: @escaping (URLRequest?) -> Void
        ) {
            guard let nextURL = request.url,
                  NetworkCapabilityProvider.isURLAllowed(nextURL, allowedDomains: allowedDomains) else {
                completionHandler(nil)
                return
            }
            completionHandler(request)
        }
    }

    public init() {}

    public func install(
        into context: JSContext,
        manifest: PluginManifest,
        permissionStore: PluginPermissionStore,
        storageStore: PluginStorageStore,
        onLog: @escaping (PluginLogEntry) -> Void
    ) {
        let pluginId = manifest.id
        let allowedDomains = manifest.allowedDomains ?? []

        let fetchAsyncFn: @convention(block) (Int, String, String, String, String) -> Void = {
            [weak context] reqId, rawURL, method, headersJSON, body in
            guard permissionStore.isAllowed(pluginId: pluginId, permission: .network),
                  let url = URL(string: rawURL),
                  Self.isURLAllowed(url, allowedDomains: allowedDomains) else {
                let denied = #"{"ok":false,"status":403,"body":"Permission 'network' denied or URL blocked"}"#
                Self.resolveFetch(in: context, reqId: reqId, payloadJSON: denied)
                return
            }
            var req = URLRequest(url: url, timeoutInterval: 8.0)
            req.httpMethod = method.isEmpty ? "GET" : method
            if let hData = headersJSON.data(using: .utf8),
               let hDict = try? JSONSerialization.jsonObject(with: hData) as? [String: String] {
                for (k, v) in hDict { req.setValue(v, forHTTPHeaderField: k) }
            }
            if !body.isEmpty {
                req.httpBody = body.data(using: .utf8)
            }
            Task {
                let resultJSON = await Self.performRequest(req, allowedDomains: allowedDomains)
                Self.resolveFetch(in: context, reqId: reqId, payloadJSON: resultJSON)
            }
        }
        context.setObject(fetchAsyncFn, forKeyedSubscript: "__ntFetchAsync" as NSString)
    }

    public func teardown(from context: JSContext) {
        context.setObject(nil, forKeyedSubscript: "__ntFetchAsync" as NSString)
    }

    nonisolated static func isURLAllowed(_ url: URL, allowedDomains: [String]) -> Bool {
        guard let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http",
              url.port != Int(LocalMCPServer.configuredPort),
              let rawHost = url.host, !rawHost.isEmpty else {
            return false
        }
        let host = rawHost.trimmingCharacters(in: CharacterSet(charactersIn: "[]")).lowercased()
        let allowed = allowedDomains
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "[]")).lowercased() }
            .filter { !$0.isEmpty }
        if !allowed.isEmpty && !allowed.contains(where: { host == $0 || host.hasSuffix(".\($0)") }) {
            return false
        }
        if isPrivateOrLoopbackHost(host) && !allowed.contains(host) {
            return false
        }
        return true
    }

    private nonisolated static func isPrivateOrLoopbackHost(_ rawHost: String) -> Bool {
        let host = rawHost.hasPrefix("::ffff:") ? String(rawHost.dropFirst(7)) : rawHost
        if host == "localhost" || host.hasSuffix(".localhost")
            || host == "::1" || host == "0:0:0:0:0:0:0:1"
            || host == "0.0.0.0"
            || host.hasPrefix("127.") || host.hasPrefix("169.254.")
            || host.hasPrefix("10.") || host.hasPrefix("192.168.")
            || host.hasPrefix("fe80:") || host.hasSuffix(".local") || host == "local" {
            return true
        }
        let octets = host.split(separator: ".")
        if octets.count == 4, octets[0] == "172", let second = Int(octets[1]), (16...31).contains(second) {
            return true
        }
        return false
    }

    private nonisolated static func performRequest(_ request: URLRequest, allowedDomains: [String]) async -> String {
        let delegate = RedirectGuardDelegate(allowedDomains: allowedDomains)
        let session = URLSession(configuration: .ephemeral, delegate: delegate, delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        do {
            let (data, response) = try await session.data(for: request)
            if data.count > maxResponseBytes {
                return #"{"ok":false,"status":413,"body":"Response exceeds 2 MB limit"}"#
            }
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            let body = String(data: data, encoding: .utf8) ?? ""
            let payload: [String: Any] = ["ok": (200...299).contains(status), "status": status, "body": body]
            if let encoded = try? JSONSerialization.data(withJSONObject: payload),
               let str = String(data: encoded, encoding: .utf8) {
                return str
            }
        } catch {
            let payload: [String: Any] = ["ok": false, "status": 0, "body": error.localizedDescription]
            if let encoded = try? JSONSerialization.data(withJSONObject: payload),
               let str = String(data: encoded, encoding: .utf8) {
                return str
            }
        }
        return #"{"ok":false,"status":0,"body":"Request failed"}"#
    }

    private static func resolveFetch(in context: JSContext?, reqId: Int, payloadJSON: String) {
        guard let context,
              let encoded = try? JSONEncoder().encode(payloadJSON),
              let jsString = String(data: encoded, encoding: .utf8) else { return }
        _ = context.evaluateScript("__ntResolveFetch(\(reqId), \(jsString))")
    }
}

public struct ConsoleCapabilityProvider: PluginCapabilityProvider {
    public init() {}

    public func install(
        into context: JSContext,
        manifest: PluginManifest,
        permissionStore: PluginPermissionStore,
        storageStore: PluginStorageStore,
        onLog: @escaping (PluginLogEntry) -> Void
    ) {
        let pluginId = manifest.id
        let logFn: @convention(block) (String, String) -> Void = { level, message in
            onLog(PluginLogEntry(pluginId: pluginId, level: level, message: message))
        }
        context.setObject(logFn, forKeyedSubscript: "__ntLog" as NSString)
    }

    public func teardown(from context: JSContext) {
        context.setObject(nil, forKeyedSubscript: "__ntLog" as NSString)
    }
}

public struct FilesCapabilityProvider: PluginCapabilityProvider {
    private static let blockedOpenExtensions: Set<String> = [
        "app", "command", "sh", "zsh", "bash", "scpt", "applescript", "pkg", "dmg", "terminal", "tool"
    ]

    public init() {}

    public func install(
        into context: JSContext,
        manifest: PluginManifest,
        permissionStore: PluginPermissionStore,
        storageStore: PluginStorageStore,
        onLog: @escaping (PluginLogEntry) -> Void
    ) {
        let pluginId = manifest.id
        let fileOpFn: @convention(block) (String, String) -> Bool = { op, rawPath in
            guard permissionStore.isAllowed(pluginId: pluginId, permission: .files),
                  !rawPath.isEmpty else { return false }
            let url = URL(fileURLWithPath: rawPath).standardizedFileURL
            guard FileManager.default.fileExists(atPath: url.path) else { return false }
            switch op {
            case "open":
                let ext = url.pathExtension.lowercased()
                let resolvedExt = url.resolvingSymlinksInPath().pathExtension.lowercased()
                if Self.blockedOpenExtensions.contains(ext) || Self.blockedOpenExtensions.contains(resolvedExt) {
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                    return false
                }
                return NSWorkspace.shared.open(url)
            case "quickLook":
                NativeFileActionsCoordinator.shared.quickLook(url: url)
                return true
            case "share":
                NativeFileActionsCoordinator.shared.share(url: url)
                return true
            default:
                return false
            }
        }
        context.setObject(fileOpFn, forKeyedSubscript: "__ntFileOp" as NSString)
    }

    public func teardown(from context: JSContext) {
        context.setObject(nil, forKeyedSubscript: "__ntFileOp" as NSString)
    }
}

public enum DefaultPluginCapabilities {
    public static func makeAll() -> [any PluginCapabilityProvider] {
        [
            StorageCapabilityProvider(),
            ClipboardCapabilityProvider(),
            OpenURLCapabilityProvider(),
            NetworkCapabilityProvider(),
            NotesCapabilityProvider(),
            FilesCapabilityProvider(),
            ConsoleCapabilityProvider()
        ]
    }
}
