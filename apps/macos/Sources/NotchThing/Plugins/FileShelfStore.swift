import AppKit
import Foundation
import Observation

public struct StashedShelfFile: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let url: URL
    public let name: String

    public init(id: UUID = UUID(), url: URL) {
        self.id = id
        self.url = url
        self.name = url.lastPathComponent
    }
}

@Observable
public final class FileShelfStore {
    public private(set) var files: [StashedShelfFile] = []

    public init() {}

    public func add(url: URL) {
        guard !files.contains(where: { $0.url == url }) else { return }
        files.insert(StashedShelfFile(url: url), at: 0)
        if files.count > 12 {
            files.removeLast(files.count - 12)
        }
    }

    public func remove(id: UUID) {
        files.removeAll { $0.id == id }
    }

    public func clearAll() {
        files.removeAll()
    }

    public static func thumbnail(for url: URL) -> NSImage {
        let ext = url.pathExtension.lowercased()
        let imageExts: Set<String> = ["png", "jpg", "jpeg", "webp", "heic", "gif", "tiff"]
        if imageExts.contains(ext), let img = NSImage(contentsOf: url) {
            return img
        }
        return NSWorkspace.shared.icon(forFile: url.path)
    }
}
