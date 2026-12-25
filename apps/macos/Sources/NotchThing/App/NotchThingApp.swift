import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    let coordinator = AppCoordinator()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NotchSettingsDefaults.retireShellStyle()
        coordinator.start()
        Task { await StyleStore.shared.license.refresh() }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            if url.isFileURL, url.pathExtension.lowercased() == StyleFile.fileExtension {
                StyleStore.shared.importFile(url)
                coordinator.openSettings(category: .appearance)
                continue
            }
            guard let route = NotchDeepLinkRoute.parse(url) else { continue }
            coordinator.pluginRuntime.pendingDeepLink = route
            coordinator.openSettings()
            NotificationCenter.default.post(name: Notification.Name("nt.selectPluginsTab"), object: nil)
            switch route {
            case .options:
                break
            case .installId(let pluginId):
                NotificationCenter.default.post(
                    name: Notification.Name("nt.requestPluginInstall"),
                    object: nil,
                    userInfo: ["pluginId": pluginId]
                )
            case .installRepo(let repo):
                NotificationCenter.default.post(
                    name: Notification.Name("nt.requestDirectInstall"),
                    object: nil,
                    userInfo: ["input": repo]
                )
            case .installZip(let zipURL, let sha256):
                var info: [String: Any] = ["input": zipURL.absoluteString]
                if let sha256, !sha256.isEmpty { info["sha256"] = sha256 }
                NotificationCenter.default.post(
                    name: Notification.Name("nt.requestDirectInstall"),
                    object: nil,
                    userInfo: info
                )
            case .installFromRegistry(let regURL, let pluginId):
                var info: [String: Any] = ["registryURL": regURL.absoluteString]
                if let pluginId, !pluginId.isEmpty { info["pluginId"] = pluginId }
                NotificationCenter.default.post(
                    name: Notification.Name("nt.requestRegistryInstall"),
                    object: nil,
                    userInfo: info
                )
            case .addRegistry(let regURL):
                NotificationCenter.default.post(
                    name: Notification.Name("nt.requestRegistryInstall"),
                    object: nil,
                    userInfo: ["registryURL": regURL.absoluteString]
                )
            }
        }
    }
}

enum ExternalMediaBridge {
    nonisolated static func poll(checkMusic: Bool, checkSpotify: Bool) -> (title: String, artist: String)? {
        for (enabled, app) in [(checkMusic, "Music"), (checkSpotify, "Spotify")] where enabled {
            let script = """
            tell application "\(app)"
                if player state is playing then return (name of current track) & "|||" & (artist of current track)
            end tell
            """
            if let raw = runOsascript(script), !raw.isEmpty {
                let parts = raw.components(separatedBy: "|||")
                let title = parts.first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if !title.isEmpty {
                    let artist = parts.count > 1 ? parts[1].trimmingCharacters(in: .whitespacesAndNewlines) : app
                    return (title, artist.isEmpty ? app : artist)
                }
            }
        }
        return nil
    }

    nonisolated private static func runOsascript(_ script: String) -> String? {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        proc.arguments = ["-e", script]
        let out = Pipe()
        proc.standardOutput = out
        proc.standardError = Pipe()
        guard (try? proc.run()) != nil else { return nil }
        proc.waitUntilExit()
        guard proc.terminationStatus == 0 else { return nil }
        return String(data: out.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

@main
struct NotchThingApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            SettingsAndLicenseView(
                pluginRuntime: appDelegate.coordinator.pluginRuntime,
                updateManager: appDelegate.coordinator.updateManager
            )
        }
    }
}
