import Foundation

/// Zero-polling filesystem watcher for `~/Library/Application Support/NotchThing/DevPlugins/`.
/// Watches the root directory, immediate plugin subfolders, and their `plugin.js`/`manifest.json`.
public final class PluginDevWatcher {
    public let devPluginsURL: URL
    private var sources: [DispatchSourceFileSystemObject] = []
    private let onReload: @MainActor () -> Void

    public init(devPluginsURL: URL, onReload: @escaping @MainActor () -> Void) {
        self.devPluginsURL = devPluginsURL
        self.onReload = onReload
    }

    public func start() {
        stop()
        try? FileManager.default.createDirectory(at: devPluginsURL, withIntermediateDirectories: true)
        watchURL(devPluginsURL)

        if let subdirs = try? FileManager.default.contentsOfDirectory(
            at: devPluginsURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) {
            for dir in subdirs {
                watchURL(dir)
                watchURL(dir.appendingPathComponent("plugin.js"))
                watchURL(dir.appendingPathComponent("manifest.json"))
            }
        }
    }

    private func watchURL(_ url: URL) {
        let fd = open(url.path, O_EVTONLY)
        guard fd >= 0 else { return }

        let dispatchSource = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .rename, .extend, .delete],
            queue: DispatchQueue.global(qos: .utility)
        )
        let callback = onReload
        dispatchSource.setEventHandler { [weak self] in
            Task { @MainActor in
                callback()
                self?.start()
            }
        }
        dispatchSource.setCancelHandler {
            close(fd)
        }
        dispatchSource.resume()
        sources.append(dispatchSource)
    }

    public func stop() {
        for source in sources {
            source.cancel()
        }
        sources.removeAll()
    }
}
