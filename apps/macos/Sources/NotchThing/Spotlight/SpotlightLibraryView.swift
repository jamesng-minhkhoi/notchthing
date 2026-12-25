import AppKit
import SwiftUI

struct SpotlightLibraryView: View {
    let library: LibraryStore
    let playback: PlaybackEngine
    let onImportFiles: () -> Void
    var onLocateTrack: (TrackRecord) -> Void = { _ in }
    let onOpenSettings: () -> Void
    let onClose: () -> Void
    var onImportBackup: (() -> Void)? = nil
    var onExportJSON: (() -> Void)? = nil
    var onExportM3U: (() -> Void)? = nil

    @State private var query = ""
    @State private var selectedTab = "All"
    @State private var selectedTrackID: UUID?
    @State private var showNewFolder = false
    @State private var newFolderName = ""
    @State private var deletedTrackTitle: String?
    @State private var undoBannerTask: Task<Void, Never>?
    @FocusState private var isSearchFocused: Bool
    @Namespace private var tabNS

    private var tabs: [String] {
        ["All", LibraryStore.defaultFolder] + library.folders.map(\.name) + ["Up Next", "Favorites"]
    }

    private var isUpNext: Bool { selectedTab == "Up Next" }

    private var displayedTracks: [TrackRecord] {
        if isUpNext { return library.filteredTracks(query: query, folder: nil, tag: nil, in: library.upNextQueue) }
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
            } else if displayedTracks.isEmpty {
                SpotlightEmptyTabView(query: query, selectedTab: selectedTab)
            } else {
                trackList
            }
            if let notice = library.damageNotice { damageBanner(notice) }
            if let deletedTrackTitle {
                undoBanner(title: deletedTrackTitle)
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
                .strokeBorder(MagnetiteColor.borderRim, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.85), radius: 28, y: 14)
        .focusEffectDisabled()
        .onAppear {
            isSearchFocused = true
            if selectedTrackID == nil { selectedTrackID = displayedTracks.first?.id }
        }
        .task(id: library.tracks.count) {
            await BookmarkStore.refreshHealth(for: library.tracks)
        }
        .onChange(of: query) { _, _ in
            selectedTrackID = displayedTracks.first?.id
        }
        // Another tab, or a queued song that started playing, can take the chosen row away.
        .onChange(of: displayedTracks.map(\.id)) { _, ids in
            if selectedTrackID.map(ids.contains) != true { selectedTrackID = ids.first }
        }
        .onChange(of: library.folders) { _, _ in
            if !tabs.contains(selectedTab) { selectedTab = "All" }
        }
        .onChange(of: library.recentlyDeleted) { _, newValue in
            if newValue == nil { deletedTrackTitle = nil }
        }
        .onKeyPress(.downArrow) { moveSelection(delta: 1); return .handled }
        .onKeyPress(.upArrow) { moveSelection(delta: -1); return .handled }
        .onKeyPress(keys: [.return]) { press in handleReturn(modifiers: press.modifiers) }
        .background { removeShortcut }
        .onExitCommand(perform: onClose)
    }

    private var searchBar: some View {
        HStack(spacing: MagnetiteSpace.s3) {
            AnimatedSearchField(
                text: $query,
                placeholder: "Search songs, artists or folders",
                isFocused: $isSearchFocused
            )
            KeycapBadge(text: "⌘K")
            Menu {
                Button("Import Local Files…", action: onImportFiles)
                if let onImportBackup { Button("Import JSON Backup…", action: onImportBackup) }
                if onExportJSON != nil || onExportM3U != nil { Divider() }
                if let onExportJSON { Button("Export JSON Backup…", action: onExportJSON) }
                if let onExportM3U { Button("Export M3U Playlist…", action: onExportM3U) }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(MagnetiteColor.textSecondary)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .accessibilityLabel("Library actions")
            Button(action: onOpenSettings) {
                Image(systemName: "gearshape")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(MagnetiteColor.textSecondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open Settings")
        }
        .padding(.horizontal, MagnetiteSpace.s4)
        .padding(.vertical, 12)
        .overlay(alignment: .bottom) { Rectangle().fill(MagnetiteColor.borderDivider).frame(height: 0.5) }
    }

    private var underlineTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(tabs, id: \.self) { tab in
                    Button {
                        withAnimation(MagnetiteMotion.subviewSlide) { selectedTab = tab }
                    } label: {
                        VStack(spacing: 6) {
                            Text(tabTitle(tab))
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
                        .padding(.horizontal, 6)
                        .padding(.top, MagnetiteSpace.s2)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.97))
                    .focusEffectDisabled()
                    .contextMenu {
                        if let folder = library.folders.first(where: { $0.name == tab }) {
                            Button("Delete Folder", role: .destructive) {
                                library.deleteFolderNonDestructively(folder)
                                if selectedTab == tab { selectedTab = "All" }
                            }
                        }
                    }
                }
                Button { showNewFolder.toggle() } label: {
                    Image(systemName: "folder.badge.plus")
                        .font(.system(size: 12))
                        .foregroundStyle(MagnetiteColor.textSecondary)
                        .padding(.horizontal, 6)
                        .padding(.top, MagnetiteSpace.s2)
                        .padding(.bottom, 6)
                        .contentShape(Rectangle())
                }
                .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.97))
                .focusEffectDisabled()
                .accessibilityLabel("New folder")
                .popover(isPresented: $showNewFolder, arrowEdge: .bottom) {
                    newFolderPopover
                }
            }
            .padding(.horizontal, MagnetiteSpace.s3)
        }
        .overlay(alignment: .bottom) { Rectangle().fill(MagnetiteColor.borderDivider).frame(height: 0.5) }
    }

    private var canReorderTracks: Bool {
        query.isEmpty && displayedTracks.count > 1
    }

    private var trackList: some View {
        SpotlightReorderList(
            tracks: displayedTracks,
            canReorder: canReorderTracks,
            selectedTrackID: $selectedTrackID,
            onDoubleTap: { playback.play($0) },
            onReorder: { movingID, targetID in
                library.reorderTrack(
                    movingID: movingID,
                    toTargetID: targetID,
                    inUpNext: isUpNext
                )
            }
        ) { track, isDragging, isSettling in
            SpotlightTrackRow(
                track: track,
                isCurrent: playback.currentTrack?.id == track.id,
                isPlaying: playback.isPlaying,
                isAdPlaying: playback.isAdPlaying,
                isSelected: selectedTrackID == track.id,
                isInUpNext: isUpNext,
                canReorder: canReorderTracks,
                isDragging: isDragging,
                isSettling: isSettling,
                folders: library.folders,
                onPlay: { toggleOrPlay(track) },
                onEnqueueNext: { library.enqueueNext(track) },
                onToggleFavorite: { library.toggleFavorite(track) },
                onMoveToFolder: { folder in library.moveTrack(track, toFolder: folder) },
                onRemove: { remove(track) },
                onLocate: { onLocateTrack(track) }
            )
        }
    }

    private var emptyState: some View {
        VStack(spacing: MagnetiteSpace.s3) {
            Spacer()
            Image(systemName: "tray.and.arrow.down")
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(MagnetiteColor.textSecondary)
            Text("Drop songs onto the notch")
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
}

private extension SpotlightLibraryView {
    var footerBar: some View {
        HStack {
            HStack(spacing: 10) {
                KeycapHint(key: "↵", label: "Play")
                KeycapHint(key: "⌘↵", label: "Play next")
                if canRemoveByKey {
                    KeycapHint(key: "⌘⌫", label: isUpNext ? "Take off Up Next" : "Remove")
                }
            }
            Spacer()
            Text("\(displayedTracks.count) track\(displayedTracks.count == 1 ? "" : "s")")
                .font(MagnetiteFont.timestamp)
                .foregroundStyle(MagnetiteColor.textSecondary)
        }
        .padding(.horizontal, MagnetiteSpace.s4)
        .padding(.vertical, 9)
        .background(Color.white.opacity(0.03))
        .overlay(alignment: .top) { Rectangle().fill(MagnetiteColor.borderDivider).frame(height: 0.5) }
    }

    var newFolderPopover: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("New Folder")
                .font(MagnetiteFont.rowSub)
                .foregroundStyle(MagnetiteColor.textSecondary)
            TextField("Folder name", text: $newFolderName)
                .textFieldStyle(.roundedBorder)
                .frame(width: 170)
                .onSubmit { createFolderAndClose() }
            HStack {
                Spacer()
                SoftPillButton(title: "Create") { createFolderAndClose() }
            }
        }
        .padding(12)
        .background(MagnetiteColor.spotlight)
    }

    func createFolderAndClose() {
        if let created = library.createFolder(named: newFolderName) {
            selectedTab = created.name
        }
        newFolderName = ""
        showNewFolder = false
    }

    func toggleOrPlay(_ track: TrackRecord) {
        if playback.currentTrack?.id == track.id, playback.status == .playing || playback.status == .paused {
            playback.togglePlayPause()
        } else {
            playback.play(track)
        }
    }

    func moveSelection(delta: Int) {
        let items = displayedTracks
        guard !items.isEmpty else { return }
        if let id = selectedTrackID, let idx = items.firstIndex(where: { $0.id == id }) {
            let next = max(0, min(items.count - 1, idx + delta))
            selectedTrackID = items[next].id
        } else {
            selectedTrackID = items.first?.id
        }
    }

    func handleReturn(modifiers: EventModifiers) -> KeyPress.Result {
        guard let target = displayedTracks.first(where: { $0.id == selectedTrackID }) ?? displayedTracks.first else {
            return .ignored
        }
        if modifiers.contains(.command) {
            library.enqueueNext(target)
        } else {
            toggleOrPlay(target)
        }
        return .handled
    }

    func tabTitle(_ tab: String) -> String {
        let queued = library.upNextQueue.count
        return tab == "Up Next" && queued > 0 ? "Up Next \(queued)" : tab
    }

    /// While something is typed, ⌘⌫ clears the search box instead.
    var canRemoveByKey: Bool { query.isEmpty && !displayedTracks.isEmpty }

    /// A key equivalent, because the search box keeps the focus and takes plain key presses.
    var removeShortcut: some View {
        // The ⌫ key sends U+007F, which SwiftUI's own `.delete` (U+0008) doesn't match outside a menu.
        ForEach([KeyEquivalent("\u{7F}"), .delete], id: \.character) { key in
            Button("Remove") {
                if let target = displayedTracks.first(where: { $0.id == selectedTrackID }) { remove(target) }
            }
            .keyboardShortcut(key, modifiers: .command)
        }
        .disabled(!canRemoveByKey)
        .opacity(0)
        .accessibilityHidden(true)
    }

    /// In Up Next this only takes the song off the list; everywhere else it leaves the library.
    func remove(_ track: TrackRecord) {
        let index = displayedTracks.firstIndex { $0.id == track.id }
        if isUpNext {
            library.removeFromQueue(track)
        } else {
            let wasCurrent = playback.currentTrack?.id == track.id
            library.removeTrack(track)
            if wasCurrent { playback.clearCurrentTrack() }
            showUndoBanner(for: track.title)
        }
        guard let index, selectedTrackID == track.id else { return }
        let left = displayedTracks
        selectedTrackID = left.isEmpty ? nil : left[min(index, left.count - 1)].id
    }

    func damageBanner(_ notice: String) -> some View {
        Label("Your library couldn't be read. \(notice)", systemImage: "exclamationmark.triangle.fill")
            .font(MagnetiteFont.rowSub)
            .foregroundStyle(MagnetiteColor.warning)
            .lineLimit(2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, MagnetiteSpace.s4)
            .padding(.vertical, 7)
    }

    func showUndoBanner(for title: String) {
        undoBannerTask?.cancel()
        withAnimation(MagnetiteMotion.snap) { deletedTrackTitle = title }
        undoBannerTask = Task {
            try? await Task.sleep(for: .seconds(6))
            guard !Task.isCancelled else { return }
            withAnimation(MagnetiteMotion.snap) { deletedTrackTitle = nil }
        }
    }

    func undoBanner(title: String) -> some View {
        HStack(spacing: 8) {
            Text("Removed \"\(title)\" from your library")
                .font(MagnetiteFont.rowSub)
                .foregroundStyle(MagnetiteColor.textPrimary)
                .lineLimit(1)
            Spacer()
            Button("Undo") {
                undoBannerTask?.cancel()
                withAnimation(MagnetiteMotion.snap) { deletedTrackTitle = nil }
                if let restored = library.undoLastDelete() { selectedTrackID = restored.id }
            }
            .buttonStyle(.plain)
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(MagnetiteColor.equalizerGreen)
        }
        .padding(.horizontal, MagnetiteSpace.s4)
        .padding(.vertical, 7)
        .background(Color.white.opacity(0.06))
        .overlay(alignment: .top) { Rectangle().fill(MagnetiteColor.borderDivider).frame(height: 0.5) }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}
