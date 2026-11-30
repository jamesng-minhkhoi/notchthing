import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    let coordinator = AppCoordinator()

    func applicationDidFinishLaunching(_ notification: Notification) {
        coordinator.start()
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls where url.scheme == "notchthing" && url.host == "install" {
            let pluginId = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            guard !pluginId.isEmpty else { continue }
            coordinator.openSettings()
            NotificationCenter.default.post(name: Notification.Name("nt.selectPluginsTab"), object: nil)
            NotificationCenter.default.post(
                name: Notification.Name("nt.requestPluginInstall"),
                object: nil,
                userInfo: ["pluginId": pluginId]
            )
        }
    }
}

@main
struct NotchThingApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            SettingsAndLicenseView(
                library: appDelegate.coordinator.library,
                licenseManager: appDelegate.coordinator.licenseManager,
                pluginRuntime: appDelegate.coordinator.pluginRuntime,
                updateManager: appDelegate.coordinator.updateManager,
                onExportJSON: { appDelegate.coordinator.exportJSON() },
                onExportM3U: { appDelegate.coordinator.exportM3U() }
            )
        }
    }
}
