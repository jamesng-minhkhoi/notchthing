import SwiftUI

struct NotchHUDView: View {
    let windowState: NotchWindowState
    let playback: PlaybackEngine
    let library: LibraryStore
    let pluginRuntime: PluginRuntimeCoordinator
    let onOpenSpotlight: () -> Void
    let onOpenPluginStore: () -> Void
    let onDetachMiniPlayer: () -> Void
    let onHandleDroppedURLs: @MainActor @Sendable ([URL], String) -> Void
    let onDropStarted: @MainActor @Sendable (String) -> Void
    let onDropFailed: @MainActor @Sendable (String) -> Void
    let onSwipeSkip: (Bool) -> Void
    let onHoverChanged: (Bool) -> Void
    let onCollapse: () -> Void
    let onDragEntered: () -> Void
    let onDragExited: () -> Void

    @Namespace private var morphNS
    @AppStorage(NotchSettingsKey.notchStyle) private var notchStyle = NotchSettingsDefaults.notchStyle
    @AppStorage(NotchSettingsKey.collapsedWidth) private var collapsedWidth = NotchSettingsDefaults.collapsedWidth
    @AppStorage(NotchSettingsKey.collapsedHeight) private var collapsedHeight = NotchSettingsDefaults.collapsedHeight
    @AppStorage(NotchSettingsKey.cornerRadius) private var cornerRadius = NotchSettingsDefaults.cornerRadius
    @AppStorage(NotchSettingsKey.pillTopOffset) private var pillTopOffset = NotchSettingsDefaults.pillTopOffset
    @AppStorage(NotchSettingsKey.expandedWidth) private var expandedWidth = NotchSettingsDefaults.expandedWidth
    @AppStorage(NotchSettingsKey.surfaceMaterial) private var surfaceMaterial = NotchSettingsDefaults.surfaceMaterial
    @AppStorage(NotchSettingsKey.rimStyle) private var rimStyle = NotchSettingsDefaults.rimStyle
    @AppStorage(NotchSettingsKey.eqStyle) private var eqStyle = NotchSettingsDefaults.eqStyle
    @AppStorage(NotchSettingsKey.idleMode) private var idleMode = NotchSettingsDefaults.idleMode
    @AppStorage(NotchSettingsKey.pillAlignment) private var pillAlignment = NotchSettingsDefaults.pillAlignment
    @AppStorage(NotchSettingsKey.hudGlowStyle) private var hudGlowStyle = NotchSettingsDefaults.hudGlowStyle
    @AppStorage(NotchSettingsKey.statusSignalStyle) private var statusSignalStyle = NotchSettingsDefaults.statusSignalStyle
    @AppStorage(NotchSettingsKey.auraColorOverride) private var auraColorOverride = NotchSettingsDefaults.auraColorOverride
    @AppStorage("nmp.twoFingerSwipe") private var twoFingerSwipe = true
    @State private var errorShakeOffset: CGFloat = 0

    private var outerHorizontalAlignment: HorizontalAlignment {
        guard !useNotchStyle else { return .center }
        switch pillAlignment {
        case "left": return .leading
        case "right": return .trailing
        default: return .center
        }
    }

    private var outerFrameAlignment: Alignment {
        guard !useNotchStyle else { return .top }
        switch pillAlignment {
        case "left": return .topLeading
        case "right": return .topTrailing
        default: return .top
        }
    }

    var body: some View {
        VStack(alignment: outerHorizontalAlignment, spacing: 0) {
            if windowState.isExpanded || windowState.toastMessage != nil {
                expandedHUD
            } else if useNotchStyle {
                collapsedNotch
            } else {
                collapsedPill
            }
            Spacer(minLength: 0)
        }
        .frame(width: max(490, expandedWidth + 60), alignment: outerFrameAlignment)
        .focusEffectDisabled()
        .onChange(of: windowState.isExpanded) { _, expanded in
            if !expanded && playback.activeSubView != .player {
                playback.setSubView(.player)
            }
        }
        .onChange(of: playback.activeSubView) { _, subView in
            windowState.isInSubView = (subView != .player || pluginRuntime.activeTabId != PluginRuntimeCoordinator.musicPluginId)
        }
        .onChange(of: pluginRuntime.activeTabId) { _, tabId in
            windowState.isInSubView = (playback.activeSubView != .player || tabId != PluginRuntimeCoordinator.musicPluginId)
        }
        .onChange(of: windowState.toastID) { _, _ in
            guard windowState.toastKind == .error, !MagnetiteMotion.reduceMotion else { return }
            Task { @MainActor in
                withAnimation(.easeInOut(duration: 0.06)) { errorShakeOffset = -3.5 }
                try? await Task.sleep(for: .milliseconds(60))
                withAnimation(.easeInOut(duration: 0.07)) { errorShakeOffset = 3.0 }
                try? await Task.sleep(for: .milliseconds(70))
                withAnimation(.easeInOut(duration: 0.06)) { errorShakeOffset = -1.5 }
                try? await Task.sleep(for: .milliseconds(60))
                withAnimation(.easeOut(duration: 0.07)) { errorShakeOffset = 0 }
            }
        }
        .onDrop(of: NotchDropLoader.supportedUTTypes, isTargeted: Binding(
            get: { windowState.isDraggingOver },
            set: { targeted in targeted ? onDragEntered() : onDragExited() }
        )) { providers in
            handleDrop(providers: providers, folder: LibraryStore.defaultFolder)
        }
    }

    private var expandedHUD: some View {
        VStack(spacing: MagnetiteSpace.s2) {
            NotchPluginTabBar(
                pluginRuntime: pluginRuntime,
                onOpenPluginStore: onOpenPluginStore
            )
            if pluginRuntime.activeTabId == PluginRuntimeCoordinator.musicPluginId {
                NotchMicroBar(
                    playback: playback,
                    windowState: windowState,
                    onCollapse: onCollapse
                )
            }
            ZStack {
                if let toastTitle = windowState.toastMessage {
                    NotchToastBanner(
                        title: toastTitle,
                        subtitle: windowState.toastSubtitle,
                        track: windowState.toastTrack,
                        kind: windowState.toastKind,
                        showPlayAction: windowState.toastShowPlayAction,
                        onPlay: { track in
                            windowState.toastMessage = nil; windowState.toastTrack = nil; playback.play(track)
                        },
                        onEnqueueNext: { track in
                            windowState.toastMessage = nil; windowState.toastTrack = nil; library.enqueueNext(track)
                        }
                    )
                    .transition(subviewTransition)
                } else if pluginRuntime.activeTabId != PluginRuntimeCoordinator.musicPluginId {
                    NotchActivePluginStage(
                        pluginRuntime: pluginRuntime,
                        pluginId: pluginRuntime.activeTabId
                    )
                    .transition(subviewTransition)
                } else if playback.activeSubView == .lyrics {
                    NotchLyricsSubView(title: liveTrack?.title ?? "", isPro: library.isPro) {
                        withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.player) }
                    }.transition(subviewTransition)
                } else if playback.activeSubView == .video, liveTrack?.source == .youtube {
                    NotchVideoSubView(playback: playback) {
                        withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.player) }
                    }.transition(subviewTransition)
                } else if playback.activeSubView == .output {
                    NotchOutputSubView(playback: playback) {
                        withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.player) }
                    }.transition(subviewTransition)
                } else {
                    playerStage
                        .transition(subviewTransition)
                }
            }
            .opacity(windowState.isDraggingOver ? 0.25 : 1.0)
            .overlay {
                if windowState.isDraggingOver {
                    NotchDropOverlay(folders: library.folders) { providers, folder in
                        handleDrop(providers: providers, folder: folder)
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
            }
            .animation(MagnetiteMotion.subviewSlide, value: playback.activeSubView)
            .animation(MagnetiteMotion.subviewSlide, value: windowState.toastMessage != nil)
        }
        .padding(.top, MagnetiteSpace.s4)
        .padding(.horizontal, MagnetiteSpace.s5 + 11)
        .padding(.bottom, 18)
        .frame(width: expandedWidth + 22)
        .background {
            ZStack {
                NotchHUDBackground(surfaceMaterial: surfaceMaterial)
                if windowState.toastMessage != nil {
                    NotchChromaBloomOverlay(
                        kind: windowState.toastKind,
                        artworkURLString: windowState.toastTrack?.artworkURLString
                    )
                    .id(windowState.toastID)
                    .transition(.opacity)
                }
            }
        }
        .clipShape(NotchEarShape(topEarRadius: 11, bottomRadius: MagnetiteRadius.hud))
        .overlay {
            let aura = NotchAuraStyle.strokeColor(pluginRuntime: pluginRuntime, hudGlowStyle: hudGlowStyle, statusSignalStyle: statusSignalStyle, auraColorOverride: auraColorOverride)
            let rimWidth: CGFloat = windowState.isDraggingOver ? 1.5 : (aura != .clear ? 1.0 : (rimStyle == "none" ? 0 : 1))
            if rimWidth > 0 {
                NotchEarShape(topEarRadius: 11, bottomRadius: MagnetiteRadius.hud, closeTop: false, inset: rimWidth / 2)
                    .stroke(windowState.isDraggingOver ? expandedRimColor : (aura != .clear ? aura : expandedRimColor), lineWidth: rimWidth)
            }
        }
        .offset(x: errorShakeOffset)
        .shadow(color: hudGlowStyle == "halo" ? NotchAuraStyle.strokeColor(pluginRuntime: pluginRuntime, hudGlowStyle: hudGlowStyle, statusSignalStyle: statusSignalStyle, auraColorOverride: auraColorOverride).opacity(0.75) : .black.opacity(0.55), radius: hudGlowStyle == "halo" ? 20 : 18, y: 8)
        .onHover(perform: onHoverChanged)
        .onExitCommand(perform: onCollapse)
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { val in
                    guard twoFingerSwipe, abs(val.translation.width) > 24 else { return }
                    onSwipeSkip(val.translation.width < 0)
                }
        )
    }

    private var playerStage: some View {
        VStack(spacing: MagnetiteSpace.s3) {
            HStack(spacing: 14) {
                NotchArtworkTile(size: 64, radius: MagnetiteRadius.art, artworkURLString: liveTrack?.artworkURLString)
                    .matchedGeometryEffect(id: "art", in: morphNS)
                VStack(alignment: .leading, spacing: 2) {
                    Text(liveTrack?.title ?? playback.externalMirrorTitle ?? "Drop a link or audio file")
                        .font(MagnetiteFont.trackTitle)
                        .foregroundStyle(MagnetiteColor.textPrimary)
                        .lineLimit(1)
                    Text(subtitleText)
                        .font(MagnetiteFont.trackArtist)
                        .foregroundStyle(MagnetiteColor.textSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                if playback.isAdPlaying && playback.canSkipAd {
                    PrimaryPillButton(title: "Skip Ad ⏭") { playback.skipYouTubeAd() }
                } else {
                    if playback.isPlaying && playback.durationSeconds == 0 && liveTrack?.source == .youtube {
                        ProgressView().controlSize(.mini).tint(MagnetiteColor.textSecondary)
                    }
                    if eqStyle != "off" {
                        FourBarEqualizer(isPlaying: playback.isPlaying, tint: equalizerTint)
                            .matchedGeometryEffect(id: "eq", in: morphNS)
                    }
                }
            }

            PrecisionPillScrub(
                elapsed: playback.elapsedSeconds,
                duration: playback.durationSeconds,
                isAd: playback.isAdPlaying,
                onSeek: { if !playback.isAdPlaying { playback.seek(to: $0) } }
            )

            HStack {
                HStack(spacing: MagnetiteSpace.s2) {
                    IconHaloButton(systemName: "backward.fill", label: "Previous Track") { onSwipeSkip(false) }
                    IconHaloButton(
                        systemName: playback.isPlaying ? "pause.fill" : "play.fill",
                        label: playback.isPlaying ? "Pause" : "Play",
                        size: 18
                    ) { playback.togglePlayPause() }
                    IconHaloButton(systemName: "forward.fill", label: "Next Track") { onSwipeSkip(true) }
                }
                Spacer()
                HStack(spacing: MagnetiteSpace.s1) {
                    if let track = liveTrack {
                        IconHaloButton(
                            systemName: track.isFavorite ? "heart.fill" : "heart",
                            label: "Favorite",
                            isActive: track.isFavorite,
                            tint: track.isFavorite ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary
                        ) { library.toggleFavorite(track) }
                    }
                    if liveTrack?.source == .youtube {
                        IconHaloButton(systemName: "play.rectangle", label: "Toggle Mini Video", tint: MagnetiteColor.textSecondary) {
                            withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.video) }
                        }
                    }
                    IconHaloButton(systemName: "quote.bubble", label: "Synced Lyrics", tint: MagnetiteColor.textSecondary) {
                        withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.lyrics) }
                    }
                    IconHaloButton(systemName: "headphones", label: "Audio Output & Tools", tint: MagnetiteColor.textSecondary) {
                        withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.output) }
                    }
                    if library.isPro {
                        IconHaloButton(systemName: "pip.enter", label: "Detach Mini Player", tint: MagnetiteColor.textSecondary) {
                            onDetachMiniPlayer()
                        }
                    }
                    IconHaloButton(systemName: "list.bullet", label: "Open Spotlight Library", tint: MagnetiteColor.textSecondary) {
                        onOpenSpotlight()
                    }
                }
            }
        }
    }
}

private extension NotchHUDView {
    var liveTrack: TrackRecord? {
        guard let current = playback.currentTrack else { return nil }
        return library.tracks.first(where: { $0.id == current.id }) ?? current
    }

    var subviewTransition: AnyTransition {
        guard !MagnetiteMotion.reduceMotion else { return .opacity }
        return .modifier(active: BlurDissolveModifier(opacity: 0, blur: 5, scale: 0.97),
                         identity: BlurDissolveModifier(opacity: 1, blur: 0, scale: 1.0))
    }

    var useNotchStyle: Bool {
        switch notchStyle {
        case "notch": return true
        case "pill": return false
        default: return windowState.hasHardwareNotch
        }
    }

    var collapsedNotch: some View {
        let ear: CGFloat = 7
        let rimWidth: CGFloat = windowState.isDraggingOver ? 1.5 : (rimStyle == "none" ? 0 : 1)
        let shape = NotchEarShape(topEarRadius: ear, bottomRadius: cornerRadius)
        let _ = pluginRuntime.host.renderRevision
        let pluginSlot = pluginRuntime.host.resolveCollapsedSlots()
        return HStack(spacing: 10) {
            if let leftNode = pluginSlot?.left, !playback.isPlaying {
                NotchNodeRenderer(node: leftNode) { _, _ in }
            } else if playback.isPlaying || (pluginRuntime.musicEnabled && liveTrack != nil) {
                NotchArtworkTile(size: 18, radius: MagnetiteRadius.xs, artworkURLString: liveTrack?.artworkURLString)
                    .matchedGeometryEffect(id: "art", in: morphNS)
            } else {
                Circle().fill(MagnetiteColor.equalizerGreen).frame(width: 6, height: 6)
            }
            if windowState.hasHardwareNotch {
                Spacer().frame(width: 112)
            } else {
                if playback.isAdPlaying { NotchAdChip() }
                Text(liveTrack?.title ?? playback.externalMirrorTitle ?? "NotchThing")
                    .font(MagnetiteFont.rowSub)
                    .foregroundStyle(MagnetiteColor.textPrimary)
                    .lineLimit(1)
                    .frame(maxWidth: max(80, collapsedWidth - 82))
            }
            if let rightNode = pluginSlot?.right {
                NotchNodeRenderer(node: rightNode) { _, _ in }
            } else if playback.isPlaying || (pluginRuntime.musicEnabled && eqStyle != "off") {
                FourBarEqualizer(isPlaying: playback.isPlaying, isDimmed: playback.status == .mirroringExternal, tint: playback.isAdPlaying ? MagnetiteColor.warning : equalizerTint)
                    .matchedGeometryEffect(id: "eq", in: morphNS)
            } else {
                Text("Ready").font(.system(size: 10, weight: .medium)).foregroundStyle(MagnetiteColor.textMuted)
            }
        }
        .padding(.horizontal, MagnetiteSpace.s3 + ear)
        .frame(width: windowState.hasHardwareNotch ? nil : collapsedWidth + ear * 2, height: windowState.hasHardwareNotch ? windowState.hardwareNotchHeight : collapsedHeight)
        .background(NotchSettingsDefaults.collapsedFill(for: surfaceMaterial, isPill: false))
        .clipShape(shape)
        .overlay {
            if rimWidth > 0 {
                NotchEarShape(topEarRadius: ear, bottomRadius: cornerRadius, closeTop: false, inset: rimWidth / 2)
                    .stroke(collapsedRimColor, lineWidth: rimWidth)
            }
        }
        .opacity(collapsedIdleOpacity)
        .contentShape(shape)
        .onHover(perform: onHoverChanged)
        .onTapGesture { withAnimation(MagnetiteMotion.expand) { windowState.isExpanded = true } }
    }

    var collapsedPill: some View {
        let pillRadius = min(cornerRadius * 1.4, collapsedHeight / 2)
        let rimWidth: CGFloat = windowState.isDraggingOver ? 1.5 : (rimStyle == "none" ? 0 : 1)
        let shape = RoundedRectangle(cornerRadius: pillRadius, style: .continuous)
        let _ = pluginRuntime.host.renderRevision
        let pluginSlot = pluginRuntime.host.resolveCollapsedSlots()
        return HStack(spacing: 8) {
            if let leftNode = pluginSlot?.left, !playback.isPlaying {
                NotchNodeRenderer(node: leftNode) { _, _ in }
            } else {
                NotchArtworkTile(size: 18, radius: MagnetiteRadius.xs, artworkURLString: liveTrack?.artworkURLString)
                    .matchedGeometryEffect(id: "art", in: morphNS)
            }
            if playback.isAdPlaying { NotchAdChip() }
            Text(liveTrack?.title ?? playback.externalMirrorTitle ?? "NotchThing")
                .font(MagnetiteFont.rowSub)
                .foregroundStyle(MagnetiteColor.textPrimary)
                .lineLimit(1)
            if let rightNode = pluginSlot?.right {
                NotchNodeRenderer(node: rightNode) { _, _ in }
            } else if eqStyle != "off" {
                FourBarEqualizer(
                    isPlaying: playback.isPlaying,
                    tint: playback.isAdPlaying ? MagnetiteColor.warning : equalizerTint
                )
                .matchedGeometryEffect(id: "eq", in: morphNS)
            }
        }
        .padding(.horizontal, MagnetiteSpace.s3)
        .frame(width: playback.isAdPlaying ? collapsedWidth + 16 : collapsedWidth, height: collapsedHeight)
        .background(shape.fill(NotchSettingsDefaults.collapsedFill(for: surfaceMaterial, isPill: true)))
        .overlay {
            if rimWidth > 0 {
                shape.strokeBorder(collapsedRimColor, lineWidth: rimWidth)
            }
        }
        .padding(.top, pillTopOffset)
        .opacity(collapsedIdleOpacity)
        .contentShape(shape)
        .onHover(perform: onHoverChanged)
        .onTapGesture { withAnimation(MagnetiteMotion.expand) { windowState.isExpanded = true } }
    }

    private var equalizerTint: Color {
        eqStyle == "tinted"
            ? Color(red: 103 / 255, green: 183 / 255, blue: 209 / 255)
            : MagnetiteColor.equalizerGreen
    }

    private var collapsedIdleOpacity: Double {
        guard !playback.isPlaying, !windowState.isDraggingOver else { return 1.0 }
        switch idleMode {
        case "dim": return 0.55
        case "hide": return 0.02
        default: return 1.0
        }
    }

    private var expandedRimColor: Color {
        if windowState.isDraggingOver { return Color.white.opacity(0.65) }
        return NotchSettingsDefaults.rimColor(for: rimStyle)
    }

    private var collapsedRimColor: Color {
        if windowState.isDraggingOver { return Color.white.opacity(0.65) }
        if playback.isAdPlaying { return MagnetiteColor.warning.opacity(0.55) }
        return NotchSettingsDefaults.rimColor(for: rimStyle)
    }

    var subtitleText: String {
        if case .error(let msg) = playback.status { return "Error · \(msg)" }
        if playback.isAdPlaying { return "Ad playing · resumes track next" }
        if let track = liveTrack {
            if playback.isPlaying && playback.durationSeconds == 0 && track.source == .youtube {
                return "Buffering stream · \(track.artist)"
            }
            return "\(track.artist) · \(track.source.rawValue)"
        }
        if let ext = playback.externalMirrorArtist { return "\(ext) · System Now Playing" }
        return "YouTube, Spotify, SoundCloud or Local"
    }

    func handleDrop(providers: [NSItemProvider], folder: String) -> Bool {
        onDragExited()
        onDropStarted(folder)
        NotchDropLoader.loadURLs(
            from: providers,
            folder: folder,
            onLoaded: onHandleDroppedURLs,
            onFailed: onDropFailed
        )
        return true
    }
}
