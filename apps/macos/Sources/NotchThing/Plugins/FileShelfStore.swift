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

    public static func thumbnail(for url: URL) -> NSImage {
        let key = url as NSURL
        if let cached = thumbnailCache.object(forKey: key) {
            return cached
        }
        let ext = url.pathExtension.lowercased()
        let imageExts: Set<String> = ["png", "jpg", "jpeg", "webp", "heic", "gif", "tiff"]
        if imageExts.contains(ext) {
            if let source = CGImageSourceCreateWithURL(url as CFURL, nil) {
                let options: [CFString: Any] = [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceShouldCacheImmediately: true,
                    kCGImageSourceThumbnailMaxPixelSize: 256
                ]
                if let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) {
                    let img = NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
                    thumbnailCache.setObject(img, forKey: key)
                    return img
                }
            }
            if let img = NSImage(contentsOf: url) {
                thumbnailCache.setObject(img, forKey: key)
                return img
            }
        }
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        thumbnailCache.setObject(icon, forKey: key)
        return icon
    }
}
