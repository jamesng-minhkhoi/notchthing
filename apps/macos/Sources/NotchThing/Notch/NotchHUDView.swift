import SwiftUI

struct NotchHUDView: View {
    let windowState: NotchWindowState
    let playback: PlaybackEngine
    let library: LibraryStore
    let pluginRuntime: PluginRuntimeCoordinator
    var styles = StyleStore.shared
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
    @AppStorage(NotchSettingsKey.idleMode) private var idleMode = NotchSettingsDefaults.idleMode
    @AppStorage(NotchSettingsKey.pillAlignment) private var pillAlignment = NotchSettingsDefaults.pillAlignment
    @AppStorage(NotchSettingsKey.hoverZone) private var hoverZone = NotchSettingsDefaults.hoverZone
    @AppStorage(NotchSettingsKey.hudGlowStyle) private var hudGlowStyle = NotchSettingsDefaults.hudGlowStyle
    @AppStorage(NotchSettingsKey.hudLayoutMode) private var hudLayoutMode = NotchSettingsDefaults.hudLayoutMode
    @AppStorage(NotchSettingsKey.statusSignalStyle) private var statusSignalStyle = NotchSettingsDefaults.statusSignalStyle
    @AppStorage(NotchSettingsKey.auraColorOverride) private var auraColorOverride = NotchSettingsDefaults.auraColorOverride
    @AppStorage("nmp.twoFingerSwipe") private var twoFingerSwipe = true
    @State private var errorShakeOffset: CGFloat = 0
    @State private var isTabStripExpanded = false
    @State private var isHoverZoneActive = false

    private var outerHorizontalAlignment: HorizontalAlignment {
        guard !useNotchStyle else { return .center }
        return pillAlignment == "left" ? .leading : (pillAlignment == "right" ? .trailing : .center)
    }

    private var outerFrameAlignment: Alignment {
        guard !useNotchStyle else { return .top }
        return pillAlignment == "left" ? .topLeading : (pillAlignment == "right" ? .topTrailing : .top)
    }

    /// Toasts and drop targets stay on the black shell, so they keep the standard look.
    private var cardStyle: NotchStyle { windowState.toastMessage == nil ? styles.active : .standard }

    private var isShowingExpanded: Bool {
        windowState.isExpanded || windowState.toastMessage != nil
    }

    private var effectiveTabId: String {
        pluginRuntime.effectiveTabId(layoutMode: hudLayoutMode)
    }

    private var isStudioOverview: Bool {
        hudLayoutMode == "studio"
            && effectiveTabId == NotchPluginTabBar.overviewTabId
            // An open Overview keeps its width under a toast; a toast from the closed notch stays compact.
            && (windowState.isExpanded || windowState.toastMessage == nil)
            && playback.activeSubView == .player
    }

    private var isFloatingPill: Bool {
        !isShowingExpanded && !useNotchStyle
    }

    var body: some View {
        VStack(alignment: outerHorizontalAlignment, spacing: 0) {
            unifiedMorphHUD
            if let coach = windowState.coach {
                // Pointer on the card holds an open HUD open, so its controls never jump away.
                OnboardingCoachCard(tour: coach).onHover { if windowState.isExpanded || !$0 { onHoverChanged($0) } }
                    .padding(.top, 14).transition(.onboardingCoach)
            }
            Spacer(minLength: 0)
        }
        .frame(
            width: NotchLayoutGeometry.desiredPanelWidth(layoutMode: hudLayoutMode, expandedWidth: expandedWidth),
            alignment: outerFrameAlignment
        )
        .animation(MagnetiteMotion.morph, value: useNotchStyle)
        .animation(MagnetiteMotion.morph, value: pillAlignment)
        .focusEffectDisabled()
        .onChange(of: windowState.isExpanded, initial: true) { _, expanded in
            pluginRuntime.isHUDExpanded = expanded
            if !expanded {
                isTabStripExpanded = false
                if playback.activeSubView != .player {
                    playback.setSubView(.player)
                }
            }
        }
        .onChange(of: playback.activeSubView) { _, subView in
            let isMusic = pluginRuntime.musicEnabled && effectiveTabId == PluginRuntimeCoordinator.musicPluginId
            windowState.isInSubView = (subView != .player && isMusic)
        }
        .onChange(of: pluginRuntime.activeTabId) { _, _ in
            let isMusic = pluginRuntime.musicEnabled && effectiveTabId == PluginRuntimeCoordinator.musicPluginId
            windowState.isInSubView = (playback.activeSubView != .player && isMusic)
        }
        .onChange(of: pluginRuntime.musicEnabled) { _, enabled in
            if !enabled {
                if playback.activeSubView != .player { playback.setSubView(.player) }
                windowState.isInSubView = false
            }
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
            isAdPlaying: pluginRuntime.musicEnabled && playback.isAdPlaying,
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
        let paidStyle = !styles.active.isStandard
        let aura = paidStyle ? .clear : NotchAuraStyle.strokeColor(
            pluginRuntime: pluginRuntime,
            hudGlowStyle: hudGlowStyle,
            statusSignalStyle: statusSignalStyle,
            auraColorOverride: auraColorOverride
        )
        let rimWidth = NotchAuraStyle.rimWidth(
            expanded: expanded,
            isDraggingOver: windowState.isDraggingOver,
            rimStyle: rimStyle,
            hudGlowStyle: hudGlowStyle
        )
        let strokeColor = windowState.isDraggingOver
            ? expandedRimColor
            : (expanded ? (aura != .clear ? aura : expandedRimColor) : collapsedRimColor)
        let shadowColor: Color = expanded && paidStyle ? .clear : expanded
            ? (hudGlowStyle == "halo" ? aura.opacity(0.75) : .black.opacity(0.55))
            : (pill ? .black.opacity(0.35) : .clear)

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
                    if windowState.toastMessage != nil, !windowState.toastKind.isPlain(track: windowState.toastTrack) {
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
        .contentShape(morphShape)
        .onContinuousHover(coordinateSpace: .local) { phase in
            handleContinuousHover(phase: phase, expanded: expanded, isPill: pill, metrics: metrics)
        }
        .padding(.top, metrics.topOffset)
        .opacity(expanded ? 1.0 : collapsedIdleOpacity)
        .offset(x: errorShakeOffset)
        .shadow(
            color: shadowColor,
            radius: expanded ? (hudGlowStyle == "halo" ? 20 : 18) : (pill ? 10 : 0),
            y: expanded ? 8 : (pill ? 4 : 0)
        )
        .onExitCommand(perform: onCollapse)
        .animation(expanded ? MagnetiteMotion.expand : MagnetiteMotion.collapse, value: expanded)
        .animation(MagnetiteMotion.sequoiaSilk, value: useNotchStyle)
        .animation(MagnetiteMotion.sequoiaSilk, value: overview && windowState.toastMessage == nil)
        .animation(MagnetiteMotion.sequoiaSilk, value: pillTopOffset)
        .animation(MagnetiteMotion.sequoiaSilk, value: pluginRuntime.activeTabId)
        .animation(MagnetiteMotion.sequoiaSilk, value: pluginRuntime.musicEnabled)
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
            ZStack {
                if overview, windowState.toastMessage == nil {
                    NotchStudioWorkspaceView(
                        pluginRuntime: pluginRuntime,
                        playback: playback,
                        look: cardStyle,
                        liveTrack: liveTrack,
                        swipeEnabled: twoFingerSwipe,
                        onSwipeSkip: onSwipeSkip,
                        onSelectPlugin: { id in
                            withAnimation(MagnetiteMotion.morph) { pluginRuntime.activeTabId = id }
                        }
                    )
                    .transition(subviewTransition)
                } else {
                    VStack(spacing: MagnetiteSpace.s2) {
                        if pluginRuntime.musicEnabled && effectiveTabId == PluginRuntimeCoordinator.musicPluginId {
                            NotchMicroBar(playback: playback, windowState: windowState, onCollapse: onCollapse)
                        }
                        dedicatedSubViewStage
                    }
                    .styledPage(cardStyle)
                    .animation(MagnetiteMotion.subviewSlide, value: playback.activeSubView)
                    .animation(MagnetiteMotion.subviewSlide, value: windowState.toastMessage != nil)
                }
            }
            .opacity(windowState.isDraggingOver ? 0.25 : 1.0)
            .overlay {
                if windowState.isDraggingOver {
                    NotchDropOverlay(
                        folders: library.folders,
                        musicEnabled: pluginRuntime.musicEnabled,
                        hasDropTarget: pluginRuntime.hasDropTarget
                    ) { providers, folder in handleDrop(providers: providers, folder: folder) }
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
            }
        }
        .padding(.top, topPad)
        .padding(.horizontal, overview ? 22 : MagnetiteSpace.s5 + 11)
        .padding(.bottom, overview ? 12 : 16)
        .animation(MagnetiteMotion.morph, value: isTabStripExpanded)
    }

    private var playerStage: some View {
        NotchPlayerStageView(
            playback: playback,
            library: library,
            liveTrack: liveTrack,
            title: resolvedTitle(fallback: "Drop a link or audio file"),
            subtitle: subtitleText,
            eqStyle: eqStyle,
            equalizerTint: cardStyle.isStandard ? equalizerTint : cardStyle.accent,
            twoFingerSwipe: twoFingerSwipe,
            morphNS: morphNS,
            onSwipeSkip: onSwipeSkip,
            onDetachMiniPlayer: onDetachMiniPlayer,
            onOpenSpotlight: onOpenSpotlight
        )
    }

    func resolvedTitle(fallback: String) -> String {
        guard pluginRuntime.musicEnabled else { return fallback }
        if playback.status == .mirroringExternal, let ext = playback.externalMirrorTitle, !ext.isEmpty { return ext }
        return liveTrack?.title ?? playback.externalMirrorTitle ?? fallback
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
        NotchLayoutGeometry.useNotchStyle(notchStyle: notchStyle, hasHardwareNotch: windowState.hasHardwareNotch)
    }

    func handleContinuousHover(phase: HoverPhase, expanded: Bool, isPill: Bool, metrics: NotchMorphMetrics) {
        let active: Bool = switch phase {
        case .active(let location):
            expanded || NotchLayoutGeometry.hoverZoneContains(
                point: location,
                bounds: CGSize(width: metrics.targetWidth ?? collapsedWidth, height: metrics.targetHeight ?? collapsedHeight),
                zone: NotchHoverZone(rawValue: hoverZone) ?? .compact,
                applyHorizontalInset: isPill
            )
        case .ended:
            false
        }
        if active != isHoverZoneActive {
            isHoverZoneActive = active
            onHoverChanged(active)
        }
    }

    func collapsedContent(isPill: Bool) -> some View {
        NotchCollapsedView(
            windowState: windowState,
            playback: playback,
            pluginRuntime: pluginRuntime,
            liveTrack: liveTrack,
            isPill: isPill,
            collapsedWidth: collapsedWidth,
            eqStyle: eqStyle,
            equalizerTint: equalizerTint,
            resolvedTitle: resolvedTitle(fallback: "NotchThing"),
            morphNS: morphNS,
            onExpand: { withAnimation(MagnetiteMotion.expand) { windowState.isExpanded = true } }
        )
    }

    private var eqStyle: String {
        pluginRuntime.musicEqualizerStyle
    }

    private var equalizerTint: Color {
        styles.active.isStandard ? NotchSettingsDefaults.equalizerTint(for: eqStyle) : styles.active.shellAccent
    }

    private var collapsedIdleOpacity: Double {
        guard !(pluginRuntime.musicEnabled && playback.isPlaying), !windowState.isDraggingOver else { return 1.0 }
        return idleMode == "dim" ? 0.55 : (idleMode == "hide" ? 0.02 : 1.0)
    }

    private var expandedRimColor: Color {
        windowState.isDraggingOver ? Color.white.opacity(0.65) : NotchSettingsDefaults.rimColor(for: rimStyle)
    }

    private var collapsedRimColor: Color {
        if windowState.isDraggingOver { return Color.white.opacity(0.65) }
        return (pluginRuntime.musicEnabled && playback.isAdPlaying)
            ? MagnetiteColor.warning.opacity(0.55)
            : NotchSettingsDefaults.rimColor(for: rimStyle)
    }

    @ViewBuilder
    var dedicatedSubViewStage: some View {
        ZStack {
            if let toastTitle = windowState.toastMessage {
                NotchToastBanner(
                    title: toastTitle,
                    subtitle: windowState.toastSubtitle,
                    track: windowState.toastTrack,
                    kind: windowState.toastKind,
                    showPlayAction: windowState.toastShowPlayAction,
                    onPlay: { track in windowState.toastMessage = nil; windowState.toastTrack = nil; playback.play(track) },
                    onEnqueueNext: { track in windowState.toastMessage = nil; windowState.toastTrack = nil; library.enqueueNext(track) }
                ).transition(subviewTransition)
            } else if !pluginRuntime.musicEnabled || effectiveTabId != PluginRuntimeCoordinator.musicPluginId {
                NotchActivePluginStage(pluginRuntime: pluginRuntime, pluginId: effectiveTabId)
                    .transition(subviewTransition)
            } else if playback.activeSubView == .lyrics {
                NotchLyricsSubView(title: liveTrack?.title ?? "") {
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
                playerStage.transition(subviewTransition)
            }
        }
    }

    var subtitleText: String {
        if case .error(let msg) = playback.status { return "Error · \(msg)" }
        if playback.isAdPlaying { return "Ad playing · resumes track next" }
        if playback.status == .mirroringExternal, let ext = playback.externalMirrorArtist { return "\(ext) · System Now Playing" }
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
