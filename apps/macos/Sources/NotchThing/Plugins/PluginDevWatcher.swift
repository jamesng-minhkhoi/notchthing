import Foundation

/// Zero-polling filesystem watcher for `~/Library/Application Support/NotchThing/DevPlugins/`.
/// Watches the root directory, immediate plugin subfolders, and their `plugin.js`/`manifest.json`.
public final class PluginDevWatcher {
    public let devPluginsURL: URL
    nonisolated(unsafe) private var sources: [DispatchSourceFileSystemObject] = []
    nonisolated(unsafe) private var pendingReload: DispatchWorkItem?
    private let onReload: @MainActor () -> Void

    public init(devPluginsURL: URL, onReload: @escaping @MainActor () -> Void) {
        self.devPluginsURL = devPluginsURL
        self.onReload = onReload
    }

    deinit {
        stop()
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
            DispatchQueue.main.async {
                guard let self else { return }
                self.pendingReload?.cancel()
                let work = DispatchWorkItem { [weak self] in
                    guard let self else { return }
                    Task { @MainActor in
                        callback()
                        self.start()
                    }
                }
                self.pendingReload = work
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1, execute: work)
            }
        }
        dispatchSource.setCancelHandler {
            close(fd)
        }
        dispatchSource.resume()
        sources.append(dispatchSource)
    }

    nonisolated public func stop() {
        pendingReload?.cancel()
        pendingReload = nil
        for source in sources {
            source.cancel()
        }
        sources.removeAll()
    }
}
