import Foundation

/// NotchThing ships as two editions of the same app. They do the same things; only the route differs where the
/// App Store asks for one, such as who delivers updates.
nonisolated enum Edition {
    #if APPSTORE
    static let isAppStore = true
    #else
    static let isAppStore = false
    #endif

    /// Plugins from outside the app. Apple has to agree before the App Store edition may run them (rule 4.7.2), so it
    /// runs the ones it ships with, and updates them only with the app. Turning this on is the whole change.
    static let allowsCommunityPlugins = !isAppStore
}

nonisolated extension URL {
    /// The person's own home folder. In the App Store edition the system's answer is the app's private container.
    public static let realHome: URL = {
        guard let entry = getpwuid(getuid()), let dir = entry.pointee.pw_dir else { return FileManager.default.homeDirectoryForCurrentUser }
        return URL(fileURLWithPath: String(cString: dir), isDirectory: true)
    }()
}
