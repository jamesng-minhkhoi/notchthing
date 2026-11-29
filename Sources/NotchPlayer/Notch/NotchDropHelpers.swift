import SwiftUI
import UniformTypeIdentifiers

func bottomNotchShape(_ radius: CGFloat) -> UnevenRoundedRectangle {
    UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius, style: .continuous)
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
    let onDropProviders: ([NSItemProvider], String) -> Bool

    var body: some View {
        VStack(spacing: MagnetiteSpace.s2) {
            Image(systemName: "arrow.down.circle.fill")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(MagnetiteColor.textPrimary)
            Text("Drop to Stash")
                .font(MagnetiteFont.rowTitle)
                .foregroundStyle(MagnetiteColor.textPrimary)
            HStack(spacing: MagnetiteSpace.s2) {
                dropPill(LibraryStore.defaultFolder, isPrimary: true)
                ForEach(folders.prefix(3)) { folder in
                    dropPill(folder.name, isPrimary: false)
                }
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

    private func dropPill(_ name: String, isPrimary: Bool) -> some View {
        SoftPillButton(title: name, isSelected: isPrimary) {}
            .onDrop(of: [.url, .fileURL, .utf8PlainText], isTargeted: nil) { providers in
                onDropProviders(providers, name)
            }
    }
}

struct NotchToastBanner: View {
    let title: String
    let subtitle: String?
    let track: TrackRecord?
    let onPlay: ((TrackRecord) -> Void)?
    let onEnqueueNext: ((TrackRecord) -> Void)?

    @State private var badgeScale: CGFloat = 0.4
    @State private var countdownScale: CGFloat = 1.0

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                ZStack(alignment: .bottomTrailing) {
                    NotchArtworkTile(size: 48, radius: MagnetiteRadius.art, artworkURLString: track?.artworkURLString)
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Color.black)
                        .frame(width: 18, height: 18)
                        .background(Circle().fill(MagnetiteColor.success))
                        .overlay(Circle().strokeBorder(Color(red: 10 / 255, green: 11 / 255, blue: 15 / 255), lineWidth: 2))
                        .offset(x: 4, y: 4)
                        .scaleEffect(badgeScale)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(MagnetiteFont.rowTitle).foregroundStyle(MagnetiteColor.textPrimary).lineLimit(1)
                    if let subtitle {
                        Text(subtitle).font(MagnetiteFont.rowSub).foregroundStyle(MagnetiteColor.textSecondary).lineLimit(1)
                    }
                }
                Spacer(minLength: 4)
                if let track {
                    if let onPlay { PrimaryPillButton(title: "Play") { onPlay(track) }.fixedSize() }
                    if let onEnqueueNext { SoftPillButton(title: "Next") { onEnqueueNext(track) }.fixedSize() }
                }
            }
            GeometryReader { geo in
                Capsule(style: .continuous)
                    .fill(Color.white.opacity(0.08))
                    .overlay(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(MagnetiteColor.success)
                            .frame(width: geo.size.width * countdownScale)
                    }
            }
            .frame(height: 2)
        }
        .onAppear {
            if !MagnetiteMotion.reduceMotion {
                withAnimation(.spring(response: 0.30, dampingFraction: 0.62)) { badgeScale = 1.0 }
                withAnimation(.linear(duration: 2.9)) { countdownScale = 0 }
            } else {
                badgeScale = 1.0
                countdownScale = 0
            }
        }
    }
}

struct NotchMicroBar: View {
    let playback: PlaybackEngine
    let windowState: NotchWindowState
    let onOpenSettings: () -> Void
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
                Text(playback.currentTrack?.source.rawValue ?? "Notch Player")
                    .font(MagnetiteFont.caption)
                    .foregroundStyle(MagnetiteColor.textMuted)
                if playback.isAdPlaying {
                    Text("· Ad Playing")
                        .font(MagnetiteFont.caption.weight(.medium))
                        .foregroundStyle(MagnetiteColor.warning)
                }
            }
            Spacer()
            Button(action: onOpenSettings) {
                Image(systemName: "gearshape")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(MagnetiteColor.textMuted)
                    .frame(width: 22, height: 18)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open Settings")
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
    var body: some View {
        if MagnetiteMotion.reduceTransparency {
            LinearGradient(colors: [MagnetiteColor.hudTop, MagnetiteColor.hudBottom], startPoint: .top, endPoint: .bottom)
        } else {
            ZStack {
                VisualEffectBackdrop(material: .hudWindow, cornerRadius: MagnetiteRadius.hud)
                LinearGradient(colors: [MagnetiteColor.hudTop, MagnetiteColor.hudBottom], startPoint: .top, endPoint: .bottom)
            }
        }
    }
}

enum NotchDropLoader {
    static func loadURLs(
        from providers: [NSItemProvider],
        folder: String,
        onLoaded: @escaping @MainActor @Sendable ([URL], String) -> Void
    ) {
        for provider in providers {
            TraceLog.write("Drop", "provider types=\(provider.registeredTypeIdentifiers)")
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier) { item, _ in
                    if let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) {
                        Task { @MainActor in onLoaded([url], folder) }
                    }
                }
            } else if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.url.identifier) { item, _ in
                    if let url = item as? URL {
                        Task { @MainActor in onLoaded([url], folder) }
                    } else if let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) {
                        Task { @MainActor in onLoaded([url], folder) }
                    }
                }
            } else if provider.hasItemConformingToTypeIdentifier(UTType.utf8PlainText.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.utf8PlainText.identifier) { item, _ in
                    let text: String? = (item as? String) ?? (item as? Data).flatMap { String(data: $0, encoding: .utf8) }
                    if let text, let url = URL(string: text.trimmingCharacters(in: .whitespacesAndNewlines)) {
                        Task { @MainActor in onLoaded([url], folder) }
                    }
                }
            }
        }
    }
}
