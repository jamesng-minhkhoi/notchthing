import Foundation
import UniformTypeIdentifiers

enum StyleFileError: LocalizedError, Equatable {
    case unreadable, tooNew, tooLarge, badPhoto

    var errorDescription: String? {
        switch self {
        case .unreadable: "This isn’t a NotchThing style, or the file is damaged."
        case .tooNew: "This style was made with a newer NotchThing. Update the app, then open it again."
        case .tooLarge: "This style file is too large to open."
        case .badPhoto: "The photo couldn’t be read. Try a JPEG, PNG or HEIC."
        }
    }
}

/// Shared `.notchstyle` files. They come from other people, so nothing in one is trusted.
enum StyleFile {
    static let fileExtension = "notchstyle"
    static let typeIdentifier = "com.notchthing.style"
    static let maxBytes = 12_000_000
    static let maxNameLength = 40

    static var contentType: UTType { UTType(filenameExtension: fileExtension) ?? .json }

    static func export(_ spec: StyleSpec, photoDirectory: URL) throws -> Data {
        var shared = spec
        shared.order = nil
        shared.photo = nil
        if spec.finish == .photo {
            if let picked = spec.photoData {
                shared.photoData = StylePhoto.jpeg(from: picked)
            } else if let name = spec.photo, StylePhoto.isPlainFileName(name) {
                shared.photoData = try? Data(contentsOf: photoDirectory.appendingPathComponent(name))
            }
            guard shared.photoData != nil else { throw StyleFileError.badPhoto }
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(shared)
    }

    static func read(_ url: URL) throws -> StyleSpec {
        let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
        guard size <= maxBytes else { throw StyleFileError.tooLarge }
        guard let data = try? Data(contentsOf: url) else { throw StyleFileError.unreadable }
        return try parse(data)
    }

    /// Returns a clean copy with a new id: only fields the editor offers survive, everything measured is measured again.
    static func parse(_ data: Data) throws -> StyleSpec {
        guard data.count <= maxBytes else { throw StyleFileError.tooLarge }
        struct Header: Decodable { let version: Int? }
        guard let header = try? JSONDecoder().decode(Header.self, from: data) else { throw StyleFileError.unreadable }
        guard header.version ?? 1 <= StyleSpec.currentVersion else { throw StyleFileError.tooNew }
        guard let found = try? JSONDecoder().decode(StyleSpec.self, from: data) else { throw StyleFileError.unreadable }
        var spec = StyleSpec(id: newID(), name: cleanName(found.name), card: found.card)
        spec.finish = found.finish
        spec.accent = found.accent
        spec.gauges = found.gauges
        if found.finish == .photo {
            guard let photo = found.photoData, StylePhoto.decode(photo, maxPixels: 64) != nil else { throw StyleFileError.badPhoto }
            spec.photoData = photo
        }
        return spec
    }

    static func newID() -> String { "mine-\(UUID().uuidString.lowercased())" }

    static func cleanName(_ raw: String) -> String {
        let oneLine = raw.components(separatedBy: .controlCharacters).joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        return oneLine.isEmpty ? "My style" : String(oneLine.prefix(maxNameLength))
    }
}
