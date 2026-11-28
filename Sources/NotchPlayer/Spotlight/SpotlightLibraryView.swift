import AppKit
import SwiftUI

final class SpotlightPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

final class SpotlightPanelController {
    private var panel: SpotlightPanel?

    func toggle<Content: View>(rootView: Content) {
        if let panel, panel.isVisible {
            close()
            return
        }
        show(rootView: rootView)
    }

    func show<Content: View>(rootView: Content) {
        if panel == nil {
            let p = SpotlightPanel(
                contentRect: NSRect(x: 0, y: 0, width: 560, height: 440),
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            p.isOpaque = false
            p.backgroundColor = .clear
            p.hasShadow = false
            p.level = .floating
            p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            panel = p
        }
        let hosting = NSHostingView(rootView: rootView)
        hosting.wantsLayer = true
        hosting.layer?.cornerRadius = MagnetiteRadius.overlay
        hosting.layer?.masksToBounds = true
        panel?.contentView = hosting
        if let screen = NSScreen.main ?? NSScreen.screens.first {
            let x = screen.visibleFrame.midX - 280
            let y = screen.visibleFrame.midY - 220 + 40
            panel?.setFrameOrigin(NSPoint(x: x, y: y))
        }
        NSApp.activate(ignoringOtherApps: true)
        panel?.makeKeyAndOrderFront(nil)
    }

    func close() {
        panel?.orderOut(nil)
    }
}

struct SpotlightLibraryView: View {
    let library: LibraryStore
    let playback: PlaybackEngine
    let onImportFiles: () -> Void
    let onUnlockPro: () -> Void
    let onClose: () -> Void

    @State private var query = ""
    @State private var selectedTab = "All"
    @State private var selectedTrackID: UUID?
    @State private var isClearing = false
    @Namespace private var tabNS

    private var tabs: [String] {
        ["All", LibraryStore.defaultFolder] + library.folders.map(\.name) + ["Up Next", "Favorites"]
    }

    private var displayedTracks: [TrackRecord] {
        if selectedTab == "Up Next" { return library.upNextQueue }
        if selectedTab == "Favorites" {
            return library.filteredTracks(query: query, folder: nil, tag: nil, favoritesOnly: true)
        }
        return library.filteredTracks(query: query, folder: selectedTab, tag: nil)
    }

    var body: some View {
        VStack(spacing: 0) {
            searchBar
            underlineTabs
            if library.tracks.isEmpty && query.isEmpty {
                emptyState
            } else {
                trackList
            }
            footerBar
        }
        .frame(width: 560, height: 440)
        .background(
            MagnetiteMotion.reduceTransparency
                ? AnyView(Color(red: 12 / 255, green: 12 / 255, blue: 16 / 255))
                : AnyView(ZStack {
                    VisualEffectBackdrop(material: .hudWindow, cornerRadius: MagnetiteRadius.overlay)
                    MagnetiteColor.spotlight
                })
        )
        .clipShape(RoundedRectangle(cornerRadius: MagnetiteRadius.overlay, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: MagnetiteRadius.overlay, style: .continuous)
                .strokeBorder(MagnetiteColor.borderRim, lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.85), radius: 28, y: 14)
        .onExitCommand(perform: onClose)
    }

    private var searchBar: some View {
        HStack(spacing: MagnetiteSpace.s3) {
            Image(systemName: "magnifyingglass").foregroundStyle(MagnetiteColor.textSecondary)
            TextField("Search tracks, folders, or #tags…", text: $query)
                .textFieldStyle(.plain)
                .font(MagnetiteFont.spotlightInput)
                .foregroundStyle(MagnetiteColor.textPrimary)
                .opacity(isClearing ? 0 : 1)
                .offset(y: isClearing ? 10 : 0)
            if !query.isEmpty {
                Button {
                    withAnimation(MagnetiteMotion.primitive) { isClearing = true }
                    Task {
                        try? await Task.sleep(for: .milliseconds(160))
                        query = ""
                        isClearing = false
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(MagnetiteColor.textSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
            Text("⌘K").font(MagnetiteFont.timestamp).foregroundStyle(MagnetiteColor.textMuted)
        }
        .padding(.horizontal, MagnetiteSpace.s4)
        .padding(.vertical, 12)
        .overlay(alignment: .bottom) { Rectangle().fill(MagnetiteColor.borderDivider).frame(height: 0.5) }
    }

    private var underlineTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: MagnetiteSpace.s4) {
                ForEach(tabs, id: \.self) { tab in
                    Button {
                        withAnimation(MagnetiteMotion.subviewSlide) { selectedTab = tab }
                    } label: {
                        VStack(spacing: 6) {
                            Text(tab)
                                .font(MagnetiteFont.tab.weight(selectedTab == tab ? .semibold : .medium))
                                .foregroundStyle(selectedTab == tab ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
                            if selectedTab == tab {
                                Rectangle()
                                    .fill(MagnetiteColor.textPrimary)
                                    .frame(height: 1.5)
                                    .matchedGeometryEffect(id: "tabIndicator", in: tabNS)
                            } else {
                                Color.clear.frame(height: 1.5)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, MagnetiteSpace.s4)
            .padding(.top, MagnetiteSpace.s2)
        }
        .overlay(alignment: .bottom) { Rectangle().fill(MagnetiteColor.borderDivider).frame(height: 0.5) }
    }

    private var trackList: some View {
        List(selection: $selectedTrackID) {
            ForEach(displayedTracks) { track in
                SpotlightTrackRow(
                    track: track,
                    isCurrent: playback.currentTrack?.id == track.id,
                    isPlaying: playback.isPlaying,
                    isSelected: selectedTrackID == track.id,
                    onPlay: { playback.play(track) },
                    onEnqueueNext: { library.enqueueNext(track) },
                    onToggleFavorite: { library.toggleFavorite(track) },
                    onRemove: { library.removeTrack(track) },
                    onLocate: onImportFiles
                )
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .onTapGesture(count: 2) { playback.play(track) }
            }
            .onMove { offsets, dest in
                if selectedTab == "Up Next" {
                    library.moveQueueItem(fromOffsets: offsets, toOffset: dest)
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    private var emptyState: some View {
        VStack(spacing: MagnetiteSpace.s3) {
            Spacer()
            Image(systemName: "tray.and.arrow.down")
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(MagnetiteColor.textSecondary)
            Text("Drop tracks onto the notch")
                .font(MagnetiteFont.trackTitle)
                .foregroundStyle(MagnetiteColor.textPrimary)
            Text("YouTube, Spotify, SoundCloud links, or audio files. Or press ⌘⇧V to paste.")
                .font(MagnetiteFont.rowSub)
                .foregroundStyle(MagnetiteColor.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)
            SoftPillButton(title: "Import Local Files…", action: onImportFiles)
            Spacer()
        }
        .padding(MagnetiteSpace.s6)
    }

    private var footerBar: some View {
        HStack {
            Text("↵ Play · ⌘↵ Next · ⌫ Del")
                .font(MagnetiteFont.timestamp)
                .foregroundStyle(MagnetiteColor.textMuted)
            Spacer()
            if !library.isPro {
                Button(action: onUnlockPro) {
                    Text("\(library.tracks.count) / \(LibraryStore.freeTrackLimit) Free · Unlock Pro →")
                        .font(MagnetiteFont.rowSub.weight(.semibold))
                        .foregroundStyle(MagnetiteColor.textPrimary)
                }
                .buttonStyle(.plain)
            } else {
                Text("\(library.tracks.count) tracks · Pro")
                    .font(MagnetiteFont.timestamp)
                    .foregroundStyle(MagnetiteColor.textSecondary)
            }
        }
        .padding(.horizontal, MagnetiteSpace.s4)
        .padding(.vertical, 9)
        .background(Color.white.opacity(0.03))
        .overlay(alignment: .top) { Rectangle().fill(MagnetiteColor.borderDivider).frame(height: 0.5) }
    }
}
