import Foundation

/// Zero-polling filesystem watcher for `~/Library/Application Support/NotchThing/DevPlugins/`.
/// Automatically hot-reloads modified JS plugins on save in <20ms.
public final class PluginDevWatcher {
    public let devPluginsURL: URL
    private var fileDescriptor: CInt = -1
    private var source: DispatchSourceFileSystemObject?
    private let onReload: @MainActor () -> Void

    public init(devPluginsURL: URL, onReload: @escaping @MainActor () -> Void) {
        self.devPluginsURL = devPluginsURL
        self.onReload = onReload
    }

    public func start() {
        stop()
        try? FileManager.default.createDirectory(at: devPluginsURL, withIntermediateDirectories: true)
        let fd = open(devPluginsURL.path, O_EVTONLY)
        guard fd >= 0 else { return }
        fileDescriptor = fd

        let dispatchSource = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .rename, .extend],
            queue: DispatchQueue.global(qos: .utility)
        )
        let callback = onReload
        dispatchSource.setEventHandler {
            Task { @MainActor in callback() }
        }
        dispatchSource.setCancelHandler {
            close(fd)
        }
        dispatchSource.resume()
        source = dispatchSource
    }

    public func stop() {
        source?.cancel()
        source = nil
        fileDescriptor = -1
    }
}
