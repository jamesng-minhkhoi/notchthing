import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    let coordinator = AppCoordinator()

    func applicationDidFinishLaunching(_ notification: Notification) {
        coordinator.start()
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
