import SwiftUI

struct SpotlightTrackRow: View {
    let track: TrackRecord
    let isCurrent: Bool
    let isPlaying: Bool
    let isSelected: Bool
    let onPlay: () -> Void
    let onEnqueueNext: () -> Void
    let onToggleFavorite: () -> Void
    let onRemove: () -> Void
    let onLocate: () -> Void

    var body: some View {
        let localStatus: TrackHealthStatus = track.source == .local
            ? BookmarkStore.resolve(
                bookmarkData: track.bookmarkData,
                fallbackPath: URL(string: track.urlString)?.path ?? track.urlString
            ).health
            : .ok

        HStack(spacing: MagnetiteSpace.s3) {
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
            } else {
                Text(isCurrent && isPlaying ? "Playing" : PrecisionPillScrub.formatTime(track.durationSeconds ?? 0))
                    .font(MagnetiteFont.timestamp)
                    .foregroundStyle(isCurrent ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: MagnetiteRadius.md, style: .continuous)
                .fill(isSelected || isCurrent ? MagnetiteColor.rowActive : .clear)
        )
        .contextMenu {
            Button("Play", action: onPlay)
            Button("Play Next", action: onEnqueueNext)
            Button(track.isFavorite ? "Unfavorite" : "Favorite", action: onToggleFavorite)
            Divider()
            Button("Remove", role: .destructive, action: onRemove)
        }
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
                NotchArtworkTile(size: 30, radius: MagnetiteRadius.sm, artworkURLString: track.artworkURLString)
            }
        }
    }
}
