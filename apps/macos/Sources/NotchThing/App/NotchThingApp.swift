import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    let coordinator = AppCoordinator()

    func applicationDidFinishLaunching(_ notification: Notification) {
        coordinator.start()
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            guard let route = NotchDeepLinkRoute.parse(url) else { continue }
            coordinator.openSettings()
            NotificationCenter.default.post(name: Notification.Name("nt.selectPluginsTab"), object: nil)
            switch route {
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
            case .installZip(let zipURL, _):
                NotificationCenter.default.post(
                    name: Notification.Name("nt.requestDirectInstall"),
                    object: nil,
                    userInfo: ["input": zipURL.absoluteString]
                )
            case .installFromRegistry(let regURL, let pluginId):
                NotificationCenter.default.post(
                    name: Notification.Name("nt.requestRegistryInstall"),
                    object: nil,
                    userInfo: ["registryURL": regURL.absoluteString, "pluginId": pluginId ?? ""]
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
                licenseManager: appDelegate.coordinator.licenseManager,
                pluginRuntime: appDelegate.coordinator.pluginRuntime,
                updateManager: appDelegate.coordinator.updateManager
            )
        }
    }
}
