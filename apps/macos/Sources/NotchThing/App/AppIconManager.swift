import AppKit

/// The three Plugin Faces tiles. `paper` is the bundle's own `AppIcon.icns` (the default);
/// the others ship beside it in `Contents/Resources` and are applied at runtime.
enum AppIconChoice: String, CaseIterable, Identifiable {
    case paper, dusk, pill

    var id: String { rawValue }

    var label: String {
        switch self {
        case .paper: return "Paper"
        case .dusk: return "Dusk"
        case .pill: return "Pill"
        }
    }

    var resourceName: String {
        switch self {
        case .paper: return "AppIcon"
        case .dusk: return "AppIcon-Dusk"
        case .pill: return "AppIcon-Pill"
        }
    }

    var image: NSImage? {
        guard let url = AppIconManager.resourceBundle.url(forResource: resourceName, withExtension: "icns") else { return nil }
        return NSImage(contentsOf: url)
    }
}

/// Applies the chosen tile to the running app (About, alerts, onboarding logo) and to the
/// installed bundle's Finder / Launchpad icon. Choosing Paper removes the custom icon, so the
/// default path never writes into the bundle.
enum AppIconManager {
    static let defaultsKey = "nt.appIcon"
    /// Where the `.icns` tiles live; the app bundle in production, a fixture in tests.
    static var resourceBundle: Bundle = .main

    static var current: AppIconChoice {
        AppIconChoice(rawValue: UserDefaults.standard.string(forKey: defaultsKey) ?? "") ?? .paper
    }

    /// The logo onboarding shows: the chosen tile, else whatever icon the process has.
    static var logo: NSImage {
        current.image ?? NSImage(named: NSImage.applicationIconName) ?? NSImage()
    }

    @discardableResult
    static func select(_ choice: AppIconChoice) -> Bool {
        UserDefaults.standard.set(choice.rawValue, forKey: defaultsKey)
        return apply(choice, writeBundleIcon: true)
    }

    /// Launch: restore the running icon, and re-stamp the Finder icon if an update replaced the bundle.
    static func applyOnLaunch() {
        let choice = current
        guard choice != .paper else { return }
        let marker = Bundle.main.bundleURL.appendingPathComponent("Icon\r").path
        apply(choice, writeBundleIcon: !FileManager.default.fileExists(atPath: marker))
    }

    @discardableResult
    private static func apply(_ choice: AppIconChoice, writeBundleIcon: Bool) -> Bool {
        NSApp.applicationIconImage = choice == .paper ? nil : choice.image
        let bundleURL = Bundle.main.bundleURL
        guard writeBundleIcon, bundleURL.pathExtension == "app" else { return true }
        let ok = NSWorkspace.shared.setIcon(choice == .paper ? nil : choice.image, forFile: bundleURL.path, options: [])
        TraceLog.write("AppIcon", "apply \(choice.rawValue) bundleWrite=\(ok)")
        return ok
    }
}
