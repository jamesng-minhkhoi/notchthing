import Foundation

/// Copies songs, plugin data and styles out of another copy of NotchThing. The other copy is only read.
/// Files are set aside first and put in place at the next launch, before anything has opened the old ones.
nonisolated enum LibraryImport {
    enum Failure: Error { case notNotchThing }

    /// Plugin code, permissions and file access stay behind: this copy has, or asks for, its own.
    static let items = ["library.json", "PluginData", "PluginPrefs", "ClipboardImages", "Styles"]
    static let incoming = "Incoming"

    static func stage(from source: URL, root: URL) throws {
        let fm = FileManager.default
        let found = items.filter { fm.fileExists(atPath: source.appendingPathComponent($0).path) }
        guard found.contains("library.json") || found.contains("PluginData"),
              source.standardizedFileURL.resolvingSymlinksInPath() != root.standardizedFileURL.resolvingSymlinksInPath() else { throw Failure.notNotchThing }
        let partial = root.appendingPathComponent("\(incoming)-\(UUID().uuidString)")
        try fm.createDirectory(at: partial, withIntermediateDirectories: true)
        do {
            for item in found { try fm.copyItem(at: source.appendingPathComponent(item), to: partial.appendingPathComponent(item)) }
            let ready = root.appendingPathComponent(incoming)
            try? fm.removeItem(at: ready)
            try fm.moveItem(at: partial, to: ready)
        } catch {
            try? fm.removeItem(at: partial)
            throw error
        }
    }

    /// Call before any store opens its files. What was here is kept next to it, never deleted.
    static func finish(root: URL) {
        let fm = FileManager.default
        let ready = root.appendingPathComponent(incoming)
        guard let found = try? fm.contentsOfDirectory(atPath: ready.path) else { return }
        let kept = root.appendingPathComponent("Before import \(UUID().uuidString.prefix(8))")
        try? fm.createDirectory(at: kept, withIntermediateDirectories: true)
        for item in found where items.contains(item) {
            let current = root.appendingPathComponent(item)
            if fm.fileExists(atPath: current.path) {
                guard (try? fm.moveItem(at: current, to: kept.appendingPathComponent(item))) != nil else { continue }
            }
            if (try? fm.moveItem(at: ready.appendingPathComponent(item), to: current)) == nil {
                try? fm.moveItem(at: kept.appendingPathComponent(item), to: current)
            }
        }
        try? fm.removeItem(at: ready)
        if (try? fm.contentsOfDirectory(atPath: kept.path))?.isEmpty == true { try? fm.removeItem(at: kept) }
    }

    static var defaultRoot: URL {
        (FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first ?? .temporaryDirectory).appendingPathComponent("NotchThing")
    }
}
