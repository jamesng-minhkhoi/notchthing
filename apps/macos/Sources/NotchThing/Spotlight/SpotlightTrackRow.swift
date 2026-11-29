import SwiftUI

struct SpotlightTrackRow: View {
    let track: TrackRecord
    let isCurrent: Bool
    let isPlaying: Bool
    let isAdPlaying: Bool
    let isSelected: Bool
    var canReorder: Bool = false
    var isDragging: Bool = false
    var isSettling: Bool = false
    let folders: [FolderRecord]
    let isPro: Bool
    let onPlay: () -> Void
    let onEnqueueNext: () -> Void
    let onToggleFavorite: () -> Void
    let onMoveToFolder: (String) -> Void
    let onRemove: () -> Void
    let onLocate: () -> Void

    @State private var isHovered = false

    var body: some View {
        let localStatus: TrackHealthStatus = track.source == .local
            ? BookmarkStore.resolve(
                bookmarkData: track.bookmarkData,
                fallbackPath: URL(string: track.urlString)?.path ?? track.urlString
            ).health
            : .ok

        HStack(spacing: MagnetiteSpace.s3) {
            if canReorder {
                DragGripDots(opacity: isDragging ? 0.85 : (isHovered ? 0.72 : 0.22))
            }
            rowArtwork(isMissing: localStatus == .missingFile)
            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(MagnetiteFont.rowTitle)
                    .foregroundStyle(localStatus == .missingFile ? MagnetiteColor.textSecondary : MagnetiteColor.textPrimary)
                    .lineLimit(1)
                Text(localStatus == .missingFile
                     ? "File moved · Local"
                     : "\(track.artist) · \(track.source.rawValue) · \(track.folderName)")
                    .font(MagnetiteFont.rowSub)
                    .foregroundStyle(localStatus == .missingFile ? MagnetiteColor.textMuted : MagnetiteColor.textSecondary)
                    .lineLimit(1)
            }
            Spacer()
            if localStatus == .missingFile {
                SoftPillButton(title: "Locate…", action: onLocate)
            } else if isCurrent && isPlaying {
                HStack(spacing: 8) {
                    if isAdPlaying {
                        Text("AD")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(MagnetiteColor.warning)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(Capsule(style: .continuous).fill(MagnetiteColor.warning.opacity(0.16)))
                    }
                    FourBarEqualizer(
                        isPlaying: true,
                        tint: isAdPlaying ? MagnetiteColor.warning : MagnetiteColor.equalizerGreen
                    )
                }
            } else {
                Text(PrecisionPillScrub.formatTime(track.durationSeconds ?? 0))
                    .font(MagnetiteFont.timestamp)
                    .foregroundStyle(isCurrent ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(height: 46)
        .background(
            RoundedRectangle(cornerRadius: MagnetiteRadius.md, style: .continuous)
                .fill(rowBackgroundColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: MagnetiteRadius.md, style: .continuous)
                .strokeBorder(rowBorderColor, lineWidth: isDragging || isSettling ? 1 : 0)
        )
        .shadow(
            color: isDragging ? Color.black.opacity(0.68) : .clear,
            radius: isDragging ? 18 : 0,
            y: isDragging ? 10 : 0
        )
        .contentShape(RoundedRectangle(cornerRadius: MagnetiteRadius.md, style: .continuous))
        .onHover { isHovered = $0 }
        .contextMenu {
            Button("Play", action: onPlay)
            Button("Play Next", action: onEnqueueNext)
            Button(track.isFavorite ? "Unfavorite" : "Favorite", action: onToggleFavorite)
            if isPro && !folders.isEmpty {
                Menu("Move to Folder") {
                    Button(LibraryStore.defaultFolder) { onMoveToFolder(LibraryStore.defaultFolder) }
                    ForEach(folders) { folder in
                        Button(folder.name) { onMoveToFolder(folder.name) }
                    }
                }
            }
            Divider()
            Button("Remove", role: .destructive, action: onRemove)
        }
    }

    private var rowBackgroundColor: Color {
        if isDragging { return Color(red: 32 / 255, green: 33 / 255, blue: 42 / 255).opacity(0.96) }
        if isSettling { return Color.white.opacity(0.12) }
        if isSelected || isCurrent { return MagnetiteColor.rowActive }
        if isHovered { return Color.white.opacity(0.04) }
        return .clear
    }

    private var rowBorderColor: Color {
        if isDragging { return MagnetiteColor.textPrimary.opacity(0.24) }
        if isSettling { return MagnetiteColor.textPrimary.opacity(0.32) }
        return .clear
    }

    private func rowArtwork(isMissing: Bool) -> some View {
        Group {
            if isMissing {
                RoundedRectangle(cornerRadius: MagnetiteRadius.sm, style: .continuous)
                    .fill(Color.white.opacity(0.06))
                    .overlay(
                        Image(systemName: "folder.badge.questionmark")
                            .font(.system(size: 12))
                            .foregroundStyle(MagnetiteColor.textSecondary)
                    )
                    .frame(width: 30, height: 30)
            } else {
                ZStack {
                    NotchArtworkTile(size: 30, radius: MagnetiteRadius.sm, artworkURLString: track.artworkURLString)
                    if isHovered {
                        Button(action: onPlay) {
                            RoundedRectangle(cornerRadius: MagnetiteRadius.sm, style: .continuous)
                                .fill(Color.black.opacity(0.65))
                                .overlay(
                                    Image(systemName: isCurrent && isPlaying ? "pause.fill" : "play.fill")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(MagnetiteColor.textPrimary)
                                )
                        }
                        .buttonStyle(.plain)
                        .frame(width: 30, height: 30)
                    }
                }
            }
        }
    }
}

struct SpotlightEmptyTabView: View {
    let query: String
    let selectedTab: String

    var body: some View {
        VStack(spacing: MagnetiteSpace.s2) {
            Spacer()
            Image(systemName: iconName)
                .font(.system(size: 22, weight: .light))
                .foregroundStyle(MagnetiteColor.textSecondary)
            Text(titleText)
                .font(MagnetiteFont.rowTitle)
                .foregroundStyle(MagnetiteColor.textPrimary)
            Text(subtitleText)
                .font(MagnetiteFont.rowSub)
                .foregroundStyle(MagnetiteColor.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 280)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var iconName: String {
        if !query.isEmpty { return "magnifyingglass" }
        if selectedTab == "Favorites" { return "heart" }
        if selectedTab == "Up Next" { return "text.line.first.and.arrowtriangle.forward" }
        return "folder"
    }

    private var titleText: String {
        if !query.isEmpty { return "No matching tracks" }
        if selectedTab == "Favorites" { return "No favorites yet" }
        if selectedTab == "Up Next" { return "Up Next is empty" }
        return "\(selectedTab) is empty"
    }

    private var subtitleText: String {
        if !query.isEmpty { return "Try a different title, artist, or #tag." }
        if selectedTab == "Favorites" { return "Click ♥ in the HUD or right-click a track to favorite." }
        if selectedTab == "Up Next" { return "Select a track and press ⌘↵ to queue it next." }
        return "Drag a link or move tracks here from context menu."
    }
}

struct KeycapBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .regular))
            .foregroundStyle(MagnetiteColor.textMuted)
            .padding(.horizontal, 5)
            .padding(.vertical, 1.5)
            .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Color.white.opacity(0.05)))
            .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(Color.white.opacity(0.09), lineWidth: 0.5))
    }
}

struct KeycapHint: View {
    let key: String
    let label: String

    var body: some View {
        HStack(spacing: 4) {
            KeycapBadge(text: key)
            Text(label)
                .font(MagnetiteFont.caption)
                .foregroundStyle(MagnetiteColor.textMuted.opacity(0.85))
        }
    }
}

struct DragGripDots: View {
    let opacity: Double

    var body: some View {
        VStack(spacing: 2.5) {
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: 2.5) {
                    Circle().fill(MagnetiteColor.textPrimary).frame(width: 2.5, height: 2.5)
                    Circle().fill(MagnetiteColor.textPrimary).frame(width: 2.5, height: 2.5)
                }
            }
        }
        .frame(width: 10, height: 18)
        .opacity(opacity)
        .animation(.easeOut(duration: 0.14), value: opacity)
    }
}
