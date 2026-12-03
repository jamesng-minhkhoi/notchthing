import AppKit
import SwiftUI

/// Generic declarative file-tile shelf with native macOS `NSItemProvider` drag-out.
struct NotchFileTilesView: View {
    let files: [FileTileItem]
    let removeActionId: String?
    let clearActionId: String?
    let emptyTitle: String
    let emptySubtitle: String
    let onAction: (String, String?) -> Void

    private static let unsafeExtensions: Set<String> = [
        "app", "command", "sh", "scpt", "pkg", "dmg", "terminal"
    ]

    @State private var hoveredIndex: Int?

    var body: some View {
        if files.isEmpty {
            VStack(spacing: 6) {
                Image(systemName: "tray.and.arrow.down")
                    .font(.system(size: 18, weight: .regular))
                    .foregroundStyle(MagnetiteColor.textSecondary)
                    .accessibilityHidden(true)
                Text(emptyTitle)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(MagnetiteColor.textPrimary)
                    .lineLimit(1)
                Text(emptySubtitle)
                    .font(.system(size: 10.5))
                    .foregroundStyle(MagnetiteColor.textMuted)
            }
            .accessibilityElement(children: .combine)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.85)
            .padding(.horizontal, 8)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .foregroundStyle(Color.white.opacity(0.22))
            )
        } else {
            VStack(alignment: .leading, spacing: 8) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(files.enumerated()), id: \.offset) { index, file in
                            tileView(file: file, index: index)
                        }
                    }
                    .padding(.vertical, 2)
                }

                HStack {
                    Text("\(files.count) stashed · drag any tile out")
                        .font(.system(size: 10.5))
                        .foregroundStyle(MagnetiteColor.textMuted)
                    Spacer()
                    if let clearActionId {
                        Button("Clear") {
                            onAction(clearActionId, nil)
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(MagnetiteColor.textSecondary)
                        .focusEffectDisabled()
                    }
                }
            }
        }
    }

    private func tileView(file: FileTileItem, index: Int) -> some View {
        let url = URL(fileURLWithPath: file.path)
        let isHovered = hoveredIndex == index
        return VStack(spacing: 5) {
            tileThumbnail(url: url, index: index, isHovered: isHovered)
            Text(file.name)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(MagnetiteColor.textPrimary)
                .lineLimit(1)
                .frame(width: 64)
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(isHovered ? 0.11 : 0.06))
        )
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onHover { hovering in
            hoveredIndex = hovering ? index : (hoveredIndex == index ? nil : hoveredIndex)
        }
        .onTapGesture {
            if Self.unsafeExtensions.contains(url.pathExtension.lowercased()) {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            } else {
                NSWorkspace.shared.open(url)
            }
        }
        .onDrag { NSItemProvider(object: url as NSURL) }
    }

    private func tileThumbnail(url: URL, index: Int, isHovered: Bool) -> some View {
        ZStack(alignment: .topTrailing) {
            NotchAsyncFileThumbnail(url: url)
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.75)
                )
            if let removeActionId {
                Button {
                    onAction(removeActionId, #"{"index":\#(index)}"#)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 15, height: 15)
                        .background(Color.black.opacity(0.72), in: Circle())
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .accessibilityLabel("Remove \(url.lastPathComponent)")
                .opacity(isHovered ? 1 : 0)
                .offset(x: 3, y: -3)
            }
        }
    }
}

/// Renders a cached or fallback icon immediately and loads high-res thumbnails asynchronously off the main thread.
struct NotchAsyncFileThumbnail: View {
    let url: URL
    @State private var loadedImage: NSImage?

    var body: some View {
        let displayImage = loadedImage
            ?? FileShelfStore.cachedThumbnail(for: url)
            ?? NSWorkspace.shared.icon(forFile: url.path)
        Image(nsImage: displayImage)
            .resizable()
            .scaledToFill()
            .task(id: url) {
                if let cached = FileShelfStore.cachedThumbnail(for: url) {
                    loadedImage = cached
                    return
                }
                loadedImage = await FileShelfStore.loadThumbnail(for: url)
            }
    }
}
