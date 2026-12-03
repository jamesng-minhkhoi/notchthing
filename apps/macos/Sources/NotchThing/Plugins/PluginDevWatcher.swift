import Foundation

/// Zero-polling filesystem watcher for `~/Library/Application Support/NotchThing/DevPlugins/`.
/// Watches the root directory, immediate plugin subfolders, and their `plugin.js`/`manifest.json`.
public final class PluginDevWatcher {
    public let devPluginsURL: URL
    private let lock = NSLock()
    nonisolated(unsafe) private var sources: [DispatchSourceFileSystemObject] = []
    nonisolated(unsafe) private var pendingReload: DispatchWorkItem?
    nonisolated(unsafe) private var isStopped = false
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
        lock.lock()
        isStopped = false
        lock.unlock()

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
        dispatchSource.setEventHandler { [weak self] in
            self?.scheduleReload()
        }
        dispatchSource.setCancelHandler {
            close(fd)
        }

        lock.lock()
        let stopped = isStopped
        if !stopped {
            sources.append(dispatchSource)
        }
        lock.unlock()

        if stopped {
            dispatchSource.cancel()
        } else {
            dispatchSource.resume()
        }
    }

    nonisolated private func scheduleReload() {
        lock.lock()
        guard !isStopped else {
            lock.unlock()
            return
        }
        pendingReload?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            Task { @MainActor in
                guard !self.isWatcherStopped() else { return }
                self.onReload()
                guard !self.isWatcherStopped() else { return }
                self.start()
            }
        }
        pendingReload = work
        lock.unlock()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1, execute: work)
    }

    nonisolated private func isWatcherStopped() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return isStopped
    }

    nonisolated public func stop() {
        lock.lock()
        isStopped = true
        pendingReload?.cancel()
        pendingReload = nil
        let activeSources = sources
        sources.removeAll()
        lock.unlock()

        for source in activeSources {
            source.cancel()
        }
    }
}
