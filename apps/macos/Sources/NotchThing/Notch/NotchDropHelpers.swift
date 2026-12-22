import AppKit
import SwiftUI
import UniformTypeIdentifiers

func bottomNotchShape(_ radius: CGFloat) -> UnevenRoundedRectangle {
    UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius, style: .continuous)
}

struct NotchEarShape: Shape {
    var topEarRadius: CGFloat
    var bottomRadius: CGFloat
    var closeTop: Bool = true
    var inset: CGFloat = 0

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(topEarRadius, bottomRadius) }
        set { topEarRadius = newValue.first; bottomRadius = newValue.second }
    }

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height - inset
        let ear = min(topEarRadius, w * 0.25, h * 0.45)
        let br = min(bottomRadius, (w - ear * 2) * 0.5, max(0, h - ear))
        let lx = ear + inset
        let rx = w - ear - inset

        var path = Path()
        if ear > 0 {
            path.move(to: CGPoint(x: inset, y: 0))
            path.addCurve(
                to: CGPoint(x: lx, y: ear),
                control1: CGPoint(x: inset + ear * 0.62, y: 0),
                control2: CGPoint(x: lx, y: ear * 0.35)
            )
        } else {
            path.move(to: CGPoint(x: lx, y: 0))
        }

        path.addLine(to: CGPoint(x: lx, y: h - br))
        path.addCurve(
            to: CGPoint(x: lx + br, y: h),
            control1: CGPoint(x: lx, y: h - br * 0.42),
            control2: CGPoint(x: lx + br * 0.42, y: h)
        )
        path.addLine(to: CGPoint(x: rx - br, y: h))
        path.addCurve(
            to: CGPoint(x: rx, y: h - br),
            control1: CGPoint(x: rx - br * 0.42, y: h),
            control2: CGPoint(x: rx, y: h - br * 0.42)
        )

        if ear > 0 {
            path.addLine(to: CGPoint(x: rx, y: ear))
            path.addCurve(
                to: CGPoint(x: w - inset, y: 0),
                control1: CGPoint(x: rx, y: ear * 0.35),
                control2: CGPoint(x: w - inset - ear * 0.62, y: 0)
            )
        } else {
            path.addLine(to: CGPoint(x: rx, y: 0))
        }

        if closeTop { path.closeSubpath() }
        return path
    }
}

struct NotchAdChip: View {
    var body: some View {
        Text("AD")
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(MagnetiteColor.warning)
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .background(Capsule(style: .continuous).fill(MagnetiteColor.warning.opacity(0.16)))
    }
}

struct NotchDropOverlay: View {
    let folders: [FolderRecord]
    var musicEnabled: Bool = true
    var hasDropTarget: Bool = true
    let onDropProviders: ([NSItemProvider], String) -> Bool

    var body: some View {
        VStack(spacing: MagnetiteSpace.s2) {
            Image(systemName: hasDropTarget ? "arrow.down.circle.fill" : "slash.circle")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(hasDropTarget ? MagnetiteColor.textPrimary : MagnetiteColor.textMuted)
            Text(overlayTitle)
                .font(MagnetiteFont.rowTitle)
                .foregroundStyle(hasDropTarget ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
            if musicEnabled {
                HStack(spacing: MagnetiteSpace.s2) {
                    dropPill(LibraryStore.defaultFolder, isPrimary: true)
                    ForEach(folders.prefix(3)) { folder in
                        dropPill(folder.name, isPrimary: false)
                    }
                }
            } else if !hasDropTarget {
                Text("Enable Music Stash or Pocket in Settings")
                    .font(MagnetiteFont.caption)
                    .foregroundStyle(MagnetiteColor.textSecondary)
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: MagnetiteRadius.md, style: .continuous)
                .fill(Color.white.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: MagnetiteRadius.md, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.22), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                )
        )
    }

    private var overlayTitle: String {
        if musicEnabled { return "Drop to Stash" }
        return hasDropTarget ? "Drop into Notch" : "No drop plugins enabled"
    }

    private func dropPill(_ name: String, isPrimary: Bool) -> some View {
        SoftPillButton(title: name, isSelected: isPrimary) {}
            .onDrop(of: NotchDropLoader.supportedUTTypes, isTargeted: nil) { providers in
                onDropProviders(providers, name)
            }
    }
}

struct NotchMicroBar: View {
    let playback: PlaybackEngine
    let windowState: NotchWindowState
    let onCollapse: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            if playback.activeSubView != .player {
                Button {
                    withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.player) }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "chevron.left").font(.system(size: 9, weight: .semibold))
                        Text("Player").font(MagnetiteFont.caption.weight(.medium))
                    }
                    .foregroundStyle(MagnetiteColor.textPrimary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule(style: .continuous).fill(Color.white.opacity(0.08)))
                }
                .buttonStyle(.plain)
            } else {
                Text(playback.currentTrack?.source.rawValue ?? "NotchThing")
                    .font(MagnetiteFont.caption)
                    .foregroundStyle(MagnetiteColor.textSecondary)
                if playback.isAdPlaying {
                    Text("· Ad Playing")
                        .font(MagnetiteFont.caption.weight(.medium))
                        .foregroundStyle(MagnetiteColor.warning)
                }
            }
            Spacer()
            Button { windowState.isPinnedOpen.toggle() } label: {
                Image(systemName: windowState.isPinnedOpen ? "pin.fill" : "pin")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(windowState.isPinnedOpen ? MagnetiteColor.textPrimary : MagnetiteColor.textMuted)
                    .frame(width: 22, height: 18)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(windowState.isPinnedOpen ? "Unpin HUD" : "Pin HUD Open")
            Button(action: onCollapse) {
                Image(systemName: "chevron.up")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(MagnetiteColor.textMuted)
                    .frame(width: 22, height: 18)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Collapse HUD")
        }
    }
}

struct NotchHUDBackground: View {
    var surfaceMaterial: String = NotchSettingsDefaults.surfaceMaterial

    var body: some View {
        if surfaceMaterial == "oled" {
            Color.black
        } else if MagnetiteMotion.reduceTransparency {
            LinearGradient(
                colors: [MagnetiteColor.hudTopOpaque, MagnetiteColor.hudBottomOpaque],
                startPoint: .top,
                endPoint: .bottom
            )
        } else {
            ZStack {
                VisualEffectBackdrop(
                    material: surfaceMaterial == "frosted" ? .popover : .hudWindow,
                    cornerRadius: MagnetiteRadius.hud
                )
                LinearGradient(
                    colors: surfaceMaterial == "frosted"
                        ? [Color(red: 28 / 255, green: 30 / 255, blue: 38 / 255).opacity(0.68), Color(red: 18 / 255, green: 20 / 255, blue: 26 / 255).opacity(0.72)]
                        : [MagnetiteColor.hudTop, MagnetiteColor.hudBottom],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
    }
}

enum NotchDropLoader {
    static let supportedUTTypes: [UTType] = [
        .url, .fileURL, .plainText, .utf8PlainText, .text, .audio, .item
    ]

    @MainActor
    static func loadURLs(
        from providers: [NSItemProvider],
        folder: String,
        onLoaded: @escaping @MainActor @Sendable ([URL], String) -> Void,
        onFailed: @escaping @MainActor @Sendable (String) -> Void
    ) {
        // Snapshot macOS drag pasteboard synchronously before it clears (fixes SwiftUI provider types=[])
        let dragPasteboardURLs = extractURLs(from: NSPasteboard(name: .drag))
        for provider in providers {
            TraceLog.write("Drop", "provider types=\(provider.registeredTypeIdentifiers)")
        }
        TraceLog.write("Drop", "dragPasteboard count=\(dragPasteboardURLs.count)")

        Task { @MainActor in
            var collected: [URL] = []
            for provider in providers {
                collected.append(contentsOf: await extractURLs(from: provider))
            }
            if collected.isEmpty {
                collected = dragPasteboardURLs
            }
            let deduped = deduplicate(collected)
            let supportedExtensions = DropParser.supportedAudioExtensions
            let expanded = await Task.detached(priority: .userInitiated) {
                expandDirectories(in: deduped, supportedExtensions: supportedExtensions)
            }.value
            TraceLog.write("Drop", "resolved batch count=\(expanded.count)")
            if expanded.isEmpty {
                onFailed("Couldn't read the dropped link or file")
            } else {
                onLoaded(expanded, folder)
            }
        }
    }

    private static func extractURLs(from pasteboard: NSPasteboard) -> [URL] {
        if let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: nil) as? [URL], !urls.isEmpty {
            return deduplicate(urls)
        }
        let webURLsType = NSPasteboard.PasteboardType("WebURLsWithTitlesPboardType")
        if let plist = pasteboard.propertyList(forType: webURLsType) as? [Any],
           let urlStrings = plist.first as? [String] {
            let parsed = urlStrings.compactMap(parseURLFromText)
            if !parsed.isEmpty { return deduplicate(parsed) }
        }
        var found: [URL] = []
        let candidateTypes: [NSPasteboard.PasteboardType] = [
            .fileURL, .URL,
            NSPasteboard.PasteboardType("public.url"),
            NSPasteboard.PasteboardType("public.utf8-plain-text"),
            .string
        ]
        for item in pasteboard.pasteboardItems ?? [] {
            for type in candidateTypes {
                if let str = item.string(forType: type) {
                    let links = extractLinks(from: str)
                    if !links.isEmpty {
                        found.append(contentsOf: links)
                        break
                    }
                }
            }
        }
        return deduplicate(found)
    }

    private static func extractURLs(from provider: NSItemProvider) async -> [URL] {
        let identifiers = [
            UTType.fileURL.identifier,
            UTType.url.identifier,
            UTType.utf8PlainText.identifier,
            UTType.plainText.identifier
        ]
        for identifier in identifiers where provider.hasItemConformingToTypeIdentifier(identifier) {
            let urls = await loadItemURLs(from: provider, typeIdentifier: identifier)
            if !urls.isEmpty { return urls }
        }
        return []
    }

    private static func loadItemURLs(from provider: NSItemProvider, typeIdentifier: String) async -> [URL] {
        await withCheckedContinuation { continuation in
            provider.loadItem(forTypeIdentifier: typeIdentifier, options: nil) { item, _ in
                var urls: [URL] = []
                if let url = item as? URL {
                    urls.append(url)
                } else if let data = item as? Data {
                    if let url = URL(dataRepresentation: data, relativeTo: nil), url.scheme != nil {
                        urls.append(url)
                    } else if let text = String(data: data, encoding: .utf8) {
                        urls.append(contentsOf: extractLinks(from: text))
                    }
                } else if let text = item as? String {
                    urls.append(contentsOf: extractLinks(from: text))
                }
                continuation.resume(returning: urls)
            }
        }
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
        guard let url = URL(string: text), let scheme = url.scheme?.lowercased() else { return nil }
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

    private static func deduplicate(_ urls: [URL]) -> [URL] {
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
