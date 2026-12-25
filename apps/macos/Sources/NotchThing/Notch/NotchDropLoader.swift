import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Where a drop was let go.
enum DropDestination: Equatable, Sendable {
    case folder(String)
    case plugin(String)
}

/// What was dropped or pasted, as it came. `text` is set only when it isn't a lone link or files.
struct DroppedContent: Equatable, Sendable {
    var urls: [URL] = []
    var text: String?

    var isEmpty: Bool { urls.isEmpty && text == nil }
}

enum NotchDropLoader {
    static let supportedUTTypes: [UTType] = [
        .url, .fileURL, .plainText, .utf8PlainText, .text, .audio, .item
    ]

    @MainActor
    static func load(
        from providers: [NSItemProvider],
        onLoaded: @escaping @MainActor @Sendable (DroppedContent) -> Void,
        onFailed: @escaping @MainActor @Sendable (String) -> Void
    ) {
        // Snapshot macOS drag pasteboard synchronously before it clears (fixes SwiftUI provider types=[])
        let dragged = content(from: NSPasteboard(name: .drag))
        for provider in providers {
            TraceLog.write("Drop", "provider types=\(provider.registeredTypeIdentifiers)")
        }

        Task { @MainActor in
            var found = DroppedContent()
            for provider in providers {
                let part = await content(from: provider)
                found.urls += part.urls
                if let text = part.text { found.text = [found.text, text].compactMap { $0 }.joined(separator: "\n") }
            }
            if found.isEmpty { found = dragged }
            found.urls = deduplicate(found.urls)
            TraceLog.write("Drop", "found urls=\(found.urls.count) text=\(found.text != nil)")
            if found.isEmpty {
                onFailed("Couldn't read what you dropped.")
            } else {
                onLoaded(found)
            }
        }
    }

    static func content(from pasteboard: NSPasteboard) -> DroppedContent {
        if let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: nil) as? [URL], !urls.isEmpty {
            return DroppedContent(urls: deduplicate(urls))
        }
        let webURLsType = NSPasteboard.PasteboardType("WebURLsWithTitlesPboardType")
        if let plist = pasteboard.propertyList(forType: webURLsType) as? [Any],
           let urlStrings = plist.first as? [String] {
            let parsed = urlStrings.compactMap(parseURLFromText)
            if !parsed.isEmpty { return DroppedContent(urls: deduplicate(parsed)) }
        }
        return pasteboard.string(forType: .string).map { content(ofText: $0) } ?? DroppedContent()
    }

    private static func content(from provider: NSItemProvider) async -> DroppedContent {
        for type in [UTType.fileURL, .url] where provider.hasItemConformingToTypeIdentifier(type.identifier) {
            let url: URL? = await withCheckedContinuation { continuation in
                provider.loadItem(forTypeIdentifier: type.identifier, options: nil) { item, _ in
                    let url = item as? URL
                        ?? (item as? Data).flatMap { URL(dataRepresentation: $0, relativeTo: nil) }
                        ?? (item as? String).flatMap(parseURLFromText)
                    continuation.resume(returning: url?.scheme == nil ? nil : url)
                }
            }
            if let url { return DroppedContent(urls: [url]) }
        }
        for type in [UTType.utf8PlainText, .plainText] where provider.hasItemConformingToTypeIdentifier(type.identifier) {
            let text: String? = await withCheckedContinuation { continuation in
                provider.loadItem(forTypeIdentifier: type.identifier, options: nil) { item, _ in
                    continuation.resume(returning: item as? String ?? (item as? Data).flatMap { String(data: $0, encoding: .utf8) })
                }
            }
            if let text { return content(ofText: text) }
        }
        return DroppedContent()
    }

    /// Only for the library: opens folders of songs and picks song links out of a sentence.
    /// A plugin gets the folder or the sentence itself.
    static func songs(in content: DroppedContent) async -> DroppedContent {
        var result = content
        if let text = content.text {
            let links = extractLinks(from: text).filter { url in
                if case .unsupported = DropParser.parse(url: url) { return false }
                return true
            }
            if !links.isEmpty {
                result.urls += links
                result.text = nil
            }
        }
        let urls = deduplicate(result.urls)
        let supportedExtensions = DropParser.supportedAudioExtensions
        result.urls = await Task.detached(priority: .userInitiated) {
            expandDirectories(in: urls, supportedExtensions: supportedExtensions)
        }.value
        return result
    }

    static func content(ofText raw: String) -> DroppedContent {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return DroppedContent() }
        if let url = parseURLFromText(text) { return DroppedContent(urls: [url]) }
        return DroppedContent(text: text)
    }

    nonisolated static func extractLinks(from rawText: String) -> [URL] {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        if let direct = parseURLFromText(trimmed) { return [direct] }
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else {
            return []
        }
        let range = NSRange(trimmed.startIndex..., in: trimmed)
        return detector.matches(in: trimmed, options: [], range: range).compactMap(\.url)
    }

    nonisolated private static func parseURLFromText(_ text: String) -> URL? {
        guard !text.contains(where: \.isWhitespace), let url = URL(string: text), let scheme = url.scheme?.lowercased() else { return nil }
        let validSchemes: Set<String> = ["http", "https", "file", "spotify"]
        return validSchemes.contains(scheme) ? url : nil
    }

    nonisolated private static func expandDirectories(
        in urls: [URL],
        supportedExtensions: Set<String>
    ) -> [URL] {
        let fm = FileManager.default
        let maxAudioFiles = 200
        let maxDepth = 5
        var result: [URL] = []
        var totalAudioCount = 0
        for url in urls {
            var isDir: ObjCBool = false
            if url.isFileURL, fm.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue {
                let enumerator = fm.enumerator(
                    at: url,
                    includingPropertiesForKeys: [.isRegularFileKey],
                    options: [.skipsHiddenFiles]
                )
                var dirAudio: [URL] = []
                while let fileURL = enumerator?.nextObject() as? URL {
                    if let level = enumerator?.level, level > maxDepth {
                        enumerator?.skipDescendants()
                        continue
                    }
                    if supportedExtensions.contains(fileURL.pathExtension.lowercased()) {
                        dirAudio.append(fileURL)
                        totalAudioCount += 1
                        if totalAudioCount >= maxAudioFiles { break }
                    }
                }
                result.append(contentsOf: dirAudio.isEmpty ? [url] : dirAudio)
                if totalAudioCount >= maxAudioFiles { break }
            } else {
                result.append(url)
            }
        }
        return result
    }

    nonisolated private static func deduplicate(_ urls: [URL]) -> [URL] {
        var seen = Set<String>()
        var out: [URL] = []
        for url in urls {
            let normalized = url.isFileURL ? url.standardizedFileURL : url
            let key = normalized.absoluteString
            if seen.insert(key).inserted { out.append(normalized) }
        }
        return out
    }
}
