import AppKit
import Foundation
import ImageIO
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

    private static let thumbnailCache: NSCache<NSURL, NSImage> = {
        let cache = NSCache<NSURL, NSImage>()
        cache.countLimit = 64
        return cache
    }()

    private struct UncheckedImageBox: @unchecked Sendable {
        let image: NSImage
    }

    public static func cachedThumbnail(for url: URL) -> NSImage? {
        thumbnailCache.object(forKey: url as NSURL)
    }

    public static func loadThumbnail(for url: URL) async -> NSImage? {
        let key = url as NSURL
        if let cached = thumbnailCache.object(forKey: key) {
            return cached
        }
        let box = await Task.detached(priority: .utility) {
            Self.buildThumbnail(for: url).map(UncheckedImageBox.init)
        }.value
        if let image = box?.image {
            thumbnailCache.setObject(image, forKey: key)
            return image
        }
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        thumbnailCache.setObject(icon, forKey: key)
        return icon
    }

    public static func thumbnail(for url: URL) -> NSImage {
        let key = url as NSURL
        if let cached = thumbnailCache.object(forKey: key) {
            return cached
        }
        let image = buildThumbnail(for: url) ?? NSWorkspace.shared.icon(forFile: url.path)
        thumbnailCache.setObject(image, forKey: key)
        return image
    }

    nonisolated private static func buildThumbnail(for url: URL) -> NSImage? {
        let ext = url.pathExtension.lowercased()
        let imageExts: Set<String> = ["png", "jpg", "jpeg", "webp", "heic", "gif", "tiff"]
        guard imageExts.contains(ext) else { return nil }
        if let source = CGImageSourceCreateWithURL(url as CFURL, nil) {
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: 256
            ]
            if let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) {
                return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
            }
        }
        return NSImage(contentsOf: url)
    }
}
