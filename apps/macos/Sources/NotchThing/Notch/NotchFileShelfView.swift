import AppKit
import SwiftUI

/// Option A (Locked): 56×56 Thumbnail Tile Row with native macOS drag-out into Slack, Mail, or Finder.
struct NotchFileShelfView: View {
    let store: FileShelfStore
    let onClearJSBadge: () -> Void
    @State private var hoveredID: UUID?

    var body: some View {
        if store.files.isEmpty {
            VStack(spacing: 6) {
                Image(systemName: "tray.and.arrow.down")
                    .font(.system(size: 18, weight: .regular))
                    .foregroundStyle(MagnetiteColor.textSecondary)
                    .accessibilityHidden(true)
                Text("Drop files here")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(MagnetiteColor.textPrimary)
                Text("Drag out anywhere")
                    .font(.system(size: 10.5))
                    .foregroundStyle(MagnetiteColor.textMuted)
            }
            .accessibilityElement(children: .combine)
            .multilineTextAlignment(.center)
            .lineLimit(1)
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
                        ForEach(store.files) { file in
                            shelfTile(file)
                        }
                    }
                    .padding(.vertical, 2)
                }

                HStack {
                    Text("\(store.files.count) stashed · drag any tile out")
                        .font(.system(size: 10.5))
                        .foregroundStyle(MagnetiteColor.textMuted)
                    Spacer()
                    Button("Clear") {
                        store.clearAll()
                        onClearJSBadge()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(MagnetiteColor.textSecondary)
                    .focusEffectDisabled()
                }
            }
        }
    }

    private func shelfTile(_ file: StashedShelfFile) -> some View {
        let isHovered = hoveredID == file.id
        return VStack(spacing: 5) {
            ZStack(alignment: .topTrailing) {
                Image(nsImage: FileShelfStore.thumbnail(for: file.url))
                    .resizable()
                    .scaledToFill()
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.75)
                    )

                if isHovered {
                    Button {
                        store.remove(id: file.id)
                        if store.files.isEmpty { onClearJSBadge() }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 15, height: 15)
                            .background(Color.black.opacity(0.72), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .focusEffectDisabled()
                    .offset(x: 3, y: -3)
                }
            }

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
            hoveredID = hovering ? file.id : (hoveredID == file.id ? nil : hoveredID)
        }
        .onTapGesture {
            NSWorkspace.shared.open(file.url)
        }
        .onDrag {
            NSItemProvider(object: file.url as NSURL)
        }
    }
}
