import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    let coordinator: AppCoordinator = {
        LibraryImport.finish(root: LibraryImport.defaultRoot)
        return AppCoordinator()
    }()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NotchSettingsDefaults.retireShellStyle()
        coordinator.start()
        Task { await StyleStore.shared.license.refresh() }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        let songs = urls.filter { $0.isFileURL && DropParser.supportedAudioExtensions.contains($0.pathExtension.lowercased()) }
        if !songs.isEmpty {
            Task { await coordinator.ingest(DroppedContent(urls: songs), to: .folder(LibraryStore.defaultFolder)) }
        }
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
