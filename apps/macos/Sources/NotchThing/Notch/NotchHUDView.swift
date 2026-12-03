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
    @AppStorage(NotchSettingsKey.hudLayoutMode) private var hudLayoutMode = NotchSettingsDefaults.hudLayoutMode
    @AppStorage(NotchSettingsKey.statusSignalStyle) private var statusSignalStyle = NotchSettingsDefaults.statusSignalStyle
    @AppStorage(NotchSettingsKey.auraColorOverride) private var auraColorOverride = NotchSettingsDefaults.auraColorOverride
    @AppStorage("nmp.twoFingerSwipe") private var twoFingerSwipe = true
    @State private var errorShakeOffset: CGFloat = 0
    @State private var isTabStripExpanded = false

    private var outerHorizontalAlignment: HorizontalAlignment {
        guard !useNotchStyle else { return .center }
        return pillAlignment == "left" ? .leading : (pillAlignment == "right" ? .trailing : .center)
    }

    private var outerFrameAlignment: Alignment {
        guard !useNotchStyle else { return .top }
        return pillAlignment == "left" ? .topLeading : (pillAlignment == "right" ? .topTrailing : .top)
    }

    private var isShowingExpanded: Bool {
        windowState.isExpanded || windowState.toastMessage != nil
    }

    private var isStudioOverview: Bool {
        hudLayoutMode == "studio"
            && pluginRuntime.activeTabId == NotchPluginTabBar.overviewTabId
            && windowState.toastMessage == nil
            && playback.activeSubView == .player
    }

    private var isFloatingPill: Bool {
        !isShowingExpanded && !useNotchStyle
    }

    var body: some View {
        VStack(alignment: outerHorizontalAlignment, spacing: 0) {
            unifiedMorphHUD
            Spacer(minLength: 0)
        }
        .frame(width: hudLayoutMode == "studio" ? 800 : max(520, expandedWidth + 90), alignment: outerFrameAlignment)
        .animation(MagnetiteMotion.morph, value: useNotchStyle)
        .animation(MagnetiteMotion.morph, value: pillAlignment)
        .focusEffectDisabled()
        .onChange(of: windowState.isExpanded) { _, expanded in
            if !expanded {
                isTabStripExpanded = false
                if playback.activeSubView != .player {
                    playback.setSubView(.player)
                }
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

    private var unifiedMorphHUD: some View {
        let expanded = isShowingExpanded
        let overview = isStudioOverview
        let pill = isFloatingPill
        let metrics = NotchMorphMetrics.resolve(
            isExpanded: expanded,
            isStudioOverview: overview,
            useNotchStyle: useNotchStyle,
            hasHardwareNotch: windowState.hasHardwareNotch,
            hardwareNotchHeight: windowState.hardwareNotchHeight,
            isAdPlaying: playback.isAdPlaying,
            collapsedWidth: collapsedWidth,
            collapsedHeight: collapsedHeight,
            expandedWidth: expandedWidth,
            cornerRadius: cornerRadius,
            pillTopOffset: pillTopOffset
        )
        let morphShape = NotchMorphShape(
            topEarRadius: metrics.topEarRadius,
            topCornerRadius: metrics.topCornerRadius,
            bottomRadius: metrics.bottomRadius
        )
        let aura = NotchAuraStyle.strokeColor(
            pluginRuntime: pluginRuntime,
            hudGlowStyle: hudGlowStyle,
            statusSignalStyle: statusSignalStyle,
            auraColorOverride: auraColorOverride
        )
        let rimWidth: CGFloat = windowState.isDraggingOver ? 1.5 : (expanded && aura != .clear ? 1.0 : (rimStyle == "none" ? 0 : 1))
        let strokeColor: Color = windowState.isDraggingOver ? expandedRimColor : (expanded ? (aura != .clear ? aura : expandedRimColor) : collapsedRimColor)
        let shadowColor: Color = expanded ? (hudGlowStyle == "halo" ? aura.opacity(0.75) : .black.opacity(0.55)) : (pill ? .black.opacity(0.35) : .clear)

        return ZStack(alignment: .top) {
            if expanded {
                expandedContent.transition(MagnetiteMotion.silkContentTransition)
            } else {
                collapsedContent(isPill: pill).transition(MagnetiteMotion.silkContentTransition)
            }
        }
        .frame(width: metrics.targetWidth, height: metrics.targetHeight, alignment: .top)
        .background {
            ZStack {
                if expanded {
                    NotchHUDBackground(surfaceMaterial: surfaceMaterial)
                    if windowState.toastMessage != nil {
                        NotchChromaBloomOverlay(kind: windowState.toastKind, artworkURLString: windowState.toastTrack?.artworkURLString)
                            .id(windowState.toastID)
                            .transition(.opacity)
                    }
                } else {
                    NotchSettingsDefaults.collapsedFill(for: surfaceMaterial, isPill: pill)
                }
            }
        }
        .clipShape(morphShape)
        .overlay {
            if rimWidth > 0 {
                NotchMorphShape(
                    topEarRadius: metrics.topEarRadius,
                    topCornerRadius: metrics.topCornerRadius,
                    bottomRadius: metrics.bottomRadius,
                    closeTop: metrics.closeTopStroke,
                    inset: rimWidth / 2
                )
                .stroke(strokeColor, lineWidth: rimWidth)
            }
        }
        .padding(.top, metrics.topOffset)
        .opacity(expanded ? 1.0 : collapsedIdleOpacity)
        .offset(x: errorShakeOffset)
        .shadow(color: shadowColor, radius: expanded ? (hudGlowStyle == "halo" ? 20 : 18) : (pill ? 10 : 0), y: expanded ? 8 : (pill ? 4 : 0))
        .contentShape(morphShape)
        .onHover(perform: onHoverChanged)
        .onExitCommand(perform: onCollapse)
        .animation(expanded ? MagnetiteMotion.expand : MagnetiteMotion.collapse, value: expanded)
        .animation(MagnetiteMotion.sequoiaSilk, value: useNotchStyle)
        .animation(MagnetiteMotion.sequoiaSilk, value: overview)
        .animation(MagnetiteMotion.sequoiaSilk, value: pillTopOffset)
        .animation(MagnetiteMotion.sequoiaSilk, value: pluginRuntime.activeTabId)
        .animation(MagnetiteMotion.sequoiaSilk, value: pluginRuntime.host.renderRevision)
        .animation(MagnetiteMotion.sequoiaSilk, value: playback.activeSubView)
        .animation(MagnetiteMotion.morph, value: cornerRadius)
    }

    private var expandedContent: some View {
        let overview = isStudioOverview
        let needsCameraClearance = windowState.hasHardwareNotch && (!overview || isTabStripExpanded)
        let topPad: CGFloat = needsCameraClearance
            ? max(34, windowState.hardwareNotchHeight + 2)
            : 6
        return VStack(spacing: MagnetiteSpace.s2) {
            NotchPluginTabBar(
                pluginRuntime: pluginRuntime,
                isWideOverview: overview,
                hasHardwareNotch: windowState.hasHardwareNotch,
                isExpandedStrip: $isTabStripExpanded,
                onOpenPluginStore: onOpenPluginStore
            )
            if overview {
                NotchStudioWorkspaceView(
                    pluginRuntime: pluginRuntime,
                    playback: playback,
                    liveTrack: liveTrack,
                    onSwipeSkip: onSwipeSkip,
                    onSelectPlugin: { id in
                        withAnimation(MagnetiteMotion.morph) {
                            pluginRuntime.activeTabId = id
                        }
                    }
                )
                .transition(subviewTransition)
            } else {
                if pluginRuntime.activeTabId == PluginRuntimeCoordinator.musicPluginId {
                    NotchMicroBar(playback: playback, windowState: windowState, onCollapse: onCollapse)
                }
                ZStack {
                    if let toastTitle = windowState.toastMessage {
                        NotchToastBanner(title: toastTitle, subtitle: windowState.toastSubtitle, track: windowState.toastTrack, kind: windowState.toastKind, showPlayAction: windowState.toastShowPlayAction, onPlay: { track in windowState.toastMessage = nil; windowState.toastTrack = nil; playback.play(track) }, onEnqueueNext: { track in windowState.toastMessage = nil; windowState.toastTrack = nil; library.enqueueNext(track) }).transition(subviewTransition)
                    } else if pluginRuntime.activeTabId != PluginRuntimeCoordinator.musicPluginId {
                        NotchActivePluginStage(pluginRuntime: pluginRuntime, pluginId: pluginRuntime.activeTabId).transition(subviewTransition)
                    } else if playback.activeSubView == .lyrics {
                        NotchLyricsSubView(title: liveTrack?.title ?? "", isPro: library.isPro) { withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.player) } }.transition(subviewTransition)
                    } else if playback.activeSubView == .video, liveTrack?.source == .youtube {
                        NotchVideoSubView(playback: playback) { withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.player) } }.transition(subviewTransition)
                    } else if playback.activeSubView == .output {
                        NotchOutputSubView(playback: playback) { withAnimation(MagnetiteMotion.subviewSlide) { playback.setSubView(.player) } }.transition(subviewTransition)
                    } else {
                        playerStage.transition(subviewTransition)
                    }
                }
                .opacity(windowState.isDraggingOver ? 0.25 : 1.0)
                .overlay {
                    if windowState.isDraggingOver {
                        NotchDropOverlay(folders: library.folders) { providers, folder in handleDrop(providers: providers, folder: folder) }
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    }
                }
                .animation(MagnetiteMotion.subviewSlide, value: playback.activeSubView)
                .animation(MagnetiteMotion.subviewSlide, value: windowState.toastMessage != nil)
            }
        }
        .padding(.top, topPad)
        .padding(.horizontal, overview ? 22 : MagnetiteSpace.s5 + 11)
        .padding(.bottom, overview ? 12 : 16)
        .animation(MagnetiteMotion.morph, value: isTabStripExpanded)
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
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { val in
                    guard twoFingerSwipe, abs(val.translation.width) > 24 else { return }
                    onSwipeSkip(val.translation.width < 0)
                }
        )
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

    func collapsedContent(isPill: Bool) -> some View {
        let _ = pluginRuntime.host.renderRevision
        let pluginSlot = pluginRuntime.host.resolveCollapsedSlots()
        let ear: CGFloat = isPill ? 0 : 7
        return HStack(spacing: isPill ? 8 : 10) {
            if let leftNode = pluginSlot?.left, !playback.isPlaying {
                NotchNodeRenderer(node: leftNode) { _, _ in }
            } else if isPill || playback.isPlaying || (pluginRuntime.musicEnabled && liveTrack != nil) {
                NotchArtworkTile(size: 18, radius: MagnetiteRadius.xs, artworkURLString: liveTrack?.artworkURLString)
                    .matchedGeometryEffect(id: "art", in: morphNS)
            } else {
                Circle().fill(MagnetiteColor.equalizerGreen).frame(width: 6, height: 6)
            }

            if !isPill && windowState.hasHardwareNotch {
                Spacer().frame(width: 112)
            } else {
                if playback.isAdPlaying { NotchAdChip() }
                Text(liveTrack?.title ?? playback.externalMirrorTitle ?? "NotchThing")
                    .font(MagnetiteFont.rowSub)
                    .foregroundStyle(MagnetiteColor.textPrimary)
                    .lineLimit(1)
                    .frame(maxWidth: isPill ? nil : max(80, collapsedWidth - 82))
            }

            if let rightNode = pluginSlot?.right {
                NotchNodeRenderer(node: rightNode) { _, _ in }
            } else if playback.isPlaying || (pluginRuntime.musicEnabled && eqStyle != "off") || (isPill && eqStyle != "off") {
                FourBarEqualizer(
                    isPlaying: playback.isPlaying,
                    isDimmed: !isPill && playback.status == .mirroringExternal,
                    tint: playback.isAdPlaying ? MagnetiteColor.warning : equalizerTint
                )
                .matchedGeometryEffect(id: "eq", in: morphNS)
            } else if !isPill {
                Text("Ready").font(.system(size: 10, weight: .medium)).foregroundStyle(MagnetiteColor.textMuted)
            }
        }
        .padding(.horizontal, MagnetiteSpace.s3 + ear)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { withAnimation(MagnetiteMotion.expand) { windowState.isExpanded = true } }
    }

    private var equalizerTint: Color {
        eqStyle == "tinted" ? Color(red: 103 / 255, green: 183 / 255, blue: 209 / 255) : MagnetiteColor.equalizerGreen
    }

    private var collapsedIdleOpacity: Double {
        guard !playback.isPlaying, !windowState.isDraggingOver else { return 1.0 }
        return idleMode == "dim" ? 0.55 : (idleMode == "hide" ? 0.02 : 1.0)
    }

    private var expandedRimColor: Color {
        windowState.isDraggingOver ? Color.white.opacity(0.65) : NotchSettingsDefaults.rimColor(for: rimStyle)
    }

    private var collapsedRimColor: Color {
        if windowState.isDraggingOver { return Color.white.opacity(0.65) }
        return playback.isAdPlaying ? MagnetiteColor.warning.opacity(0.55) : NotchSettingsDefaults.rimColor(for: rimStyle)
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
        NotchDropLoader.loadURLs(from: providers, folder: folder, onLoaded: onHandleDroppedURLs, onFailed: onDropFailed)
        return true
    }
}
