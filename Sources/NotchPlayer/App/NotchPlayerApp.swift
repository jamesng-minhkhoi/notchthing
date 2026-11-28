import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    let coordinator = AppCoordinator()

    func applicationDidFinishLaunching(_ notification: Notification) {
        coordinator.start()
    }
}

@main
struct NotchPlayerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            SettingsAndLicenseView(
                library: appDelegate.coordinator.library,
                licenseManager: appDelegate.coordinator.licenseManager,
                onExportJSON: { appDelegate.coordinator.exportJSON() },
                onExportM3U: { appDelegate.coordinator.exportM3U() }
            )
        }
    }
}
