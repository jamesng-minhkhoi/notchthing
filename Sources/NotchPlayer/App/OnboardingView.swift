import ServiceManagement
import SwiftUI

private struct OnboardingSampleTrack: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let urlString: String
    let symbol: String
    let colors: [Color]

    var url: URL? { URL(string: urlString) }
}

private enum OnboardingStep: Int, CaseIterable, Identifiable {
    case drop = 0, controls, library, ready
    var id: Int { rawValue }

    var label: String {
        switch self {
        case .drop: "Try a Drop"
        case .controls: "Notch Controls"
        case .library: "Library & Order"
        case .ready: "Shortcuts & Ready"
        }
    }

    var heading: String {
        switch self {
        case .drop: "Drag a track onto the notch"
        case .controls: "Hover, Scrub & Pin"
        case .library: "Spotlight Library (⌘K)"
        case .ready: "Fast Gestures & Launch"
        }
    }

    var subheading: String {
        switch self {
        case .drop: "Grab a sample below and drop it onto the notch at the top of your screen — or click Try it."
        case .controls: "Hover the notch to expand, scrub the timeline, or pin the player open."
        case .library: "Search tracks, folders & #tags instantly — and drag any row to reorder."
        case .ready: "Paste any copied URL with ⌘⇧V, or two-finger swipe on the HUD to skip."
        }
    }
}

struct OnboardingView: View {
    let onTrySample: (URL) -> Void
    let onFinish: () -> Void

    @AppStorage(NotchSettingsKey.notchStyle) private var notchStyle = NotchSettingsDefaults.notchStyle
    @AppStorage("nmp.hoverToExpand") private var hoverToExpand = true

    @State private var step: OnboardingStep = .drop
    @State private var hoveredStep: OnboardingStep?
    @State private var stashedSampleIDs: Set<String> = []
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @Namespace private var sidebarNS

    private let samples: [OnboardingSampleTrack] = [
        OnboardingSampleTrack(
            id: "lofi",
            title: "lofi hip hop radio — beats to study to",
            subtitle: "Lofi Girl · YouTube · Drag up ↑",
            urlString: "https://www.youtube.com/watch?v=jfKfPfyJRdk",
            symbol: "play.fill",
            colors: [Color(red: 99 / 255, green: 102 / 255, blue: 241 / 255), Color(red: 49 / 255, green: 46 / 255, blue: 129 / 255)]
        ),
        OnboardingSampleTrack(
            id: "ambient",
            title: "a little reason to be happy",
            subtitle: "Sailence · YouTube · Drag up ↑",
            urlString: "https://www.youtube.com/watch?v=HjdwKU5z8zk",
            symbol: "moon.stars.fill",
            colors: [Color(red: 14 / 255, green: 165 / 255, blue: 233 / 255), Color(red: 30 / 255, green: 58 / 255, blue: 95 / 255)]
        )
    ]

    private var stepTransition: AnyTransition {
        guard !MagnetiteMotion.reduceMotion else { return .opacity }
        return .modifier(
            active: BlurDissolveModifier(opacity: 0, blur: 4, scale: 0.98),
            identity: BlurDissolveModifier(opacity: 1, blur: 0, scale: 1.0)
        )
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            mainStage
        }
        .frame(width: 680, height: 440)
        .background(Color(red: 13 / 255, green: 13 / 255, blue: 18 / 255))
        .preferredColorScheme(.dark)
        .focusEffectDisabled()
        .onChange(of: notchStyle) { _, _ in
            NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil)
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Circle()
                    .fill(LinearGradient(
                        colors: [Color(red: 99 / 255, green: 102 / 255, blue: 241 / 255), Color(red: 236 / 255, green: 72 / 255, blue: 153 / 255)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .overlay(Image(systemName: "waveform").font(.system(size: 12, weight: .bold)).foregroundStyle(.white))
                    .frame(width: 28, height: 28)

                VStack(alignment: .leading, spacing: 1) {
                    Text("Notch Player")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(MagnetiteColor.textPrimary)
                    Text("Quick Guide")
                        .font(.system(size: 10.5))
                        .foregroundStyle(MagnetiteColor.textSecondary)
                }
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 14)

            ForEach(OnboardingStep.allCases) { item in
                sidebarStepRow(item)
            }

            Spacer()

            HStack(spacing: 6) {
                Text("Style")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(MagnetiteColor.textMuted)
                Spacer()
                Menu {
                    Button("Auto") { notchStyle = "auto" }
                    Button("Notch") { notchStyle = "notch" }
                    Button("Floating Pill") { notchStyle = "pill" }
                } label: {
                    Text(notchStyle == "pill" ? "Pill" : (notchStyle == "notch" ? "Notch" : "Auto"))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(MagnetiteColor.textPrimary)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .focusEffectDisabled()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 9.5))
                    .foregroundStyle(MagnetiteColor.textSecondary)
                    .allowsHitTesting(false)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white.opacity(0.04)))
        }
        .padding(.top, 42)
        .padding(.horizontal, 12)
        .padding(.bottom, 14)
        .frame(width: 220)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(red: 17 / 255, green: 17 / 255, blue: 23 / 255))
        .overlay(alignment: .trailing) {
            Rectangle().fill(Color.white.opacity(0.07)).frame(width: 0.75)
        }
    }

    private func sidebarStepRow(_ item: OnboardingStep) -> some View {
        let isSelected = step == item
        let isDone = item.rawValue < step.rawValue
        let isHovered = hoveredStep == item
        return Button {
            withAnimation(MagnetiteMotion.subviewSlide) { step = item }
        } label: {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(isSelected
                              ? Color(red: 59 / 255, green: 130 / 255, blue: 246 / 255)
                              : (isDone ? MagnetiteColor.success.opacity(0.22) : Color.white.opacity(0.08)))
                        .frame(width: 20, height: 20)
                    if isDone {
                        Image(systemName: "checkmark")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(MagnetiteColor.success)
                    } else {
                        Text("\(item.rawValue + 1)")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(isSelected ? .white : MagnetiteColor.textSecondary)
                    }
                }
                Text(item.label)
                    .font(.system(size: 12.5, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.white.opacity(0.10))
                        .matchedGeometryEffect(id: "onboardingSidebarPill", in: sidebarNS)
                } else if isHovered {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.white.opacity(0.045))
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.985))
        .focusEffectDisabled()
        .onHover { hov in
            withAnimation(.easeOut(duration: 0.14)) {
                hoveredStep = hov ? item : (hoveredStep == item ? nil : hoveredStep)
            }
        }
    }

    private var mainStage: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .leading) {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(step.heading)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(MagnetiteColor.textPrimary)
                        Text(step.subheading)
                            .font(.system(size: 12.5))
                            .foregroundStyle(MagnetiteColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    stepContent
                }
                .id(step)
                .transition(stepTransition)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding(.horizontal, 26)
            .padding(.top, 28)
            .padding(.bottom, 12)

            HStack {
                Button {
                    if step == .drop {
                        onFinish()
                    } else if let prev = OnboardingStep(rawValue: step.rawValue - 1) {
                        withAnimation(MagnetiteMotion.subviewSlide) { step = prev }
                    }
                } label: {
                    Text(step == .drop ? "Skip" : "Back")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(MagnetiteColor.textSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .contentShape(Rectangle())
                }
                .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.96))
                .focusEffectDisabled()

                Spacer()

                PrimaryPillButton(title: step == .ready ? "Start Listening →" : "Continue") {
                    if let next = OnboardingStep(rawValue: step.rawValue + 1) {
                        withAnimation(MagnetiteMotion.subviewSlide) { step = next }
                    } else {
                        onFinish()
                    }
                }
                .focusEffectDisabled()
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .overlay(alignment: .top) { Rectangle().fill(Color.white.opacity(0.06)).frame(height: 0.5) }
        }
    }

    @ViewBuilder
    private var stepContent: some View {
        switch step {
        case .drop:
            VStack(spacing: 10) {
                ForEach(samples) { sample in
                    sampleDragCard(sample)
                }
            }
        case .controls:
            SettingsGroupBox {
                guideRow(icon: "cursorarrow.motionlines", tint: Color(red: 56 / 255, green: 189 / 255, blue: 248 / 255), title: "Hover to expand", subtitle: "Dwell over the notch, or switch to click-to-open")
                guideRow(icon: "pin.fill", tint: Color(red: 99 / 255, green: 102 / 255, blue: 241 / 255), title: "Pin & Subviews", subtitle: "Pin HUD open, or switch to Video, Lyrics & Audio Output")
                guideRow(icon: "slider.horizontal.3", tint: Color(red: 52 / 255, green: 211 / 255, blue: 153 / 255), title: "Precision scrub", subtitle: "Drag anywhere on the timeline bar to seek seamlessly", isLast: true)
            }
        case .library:
            SettingsGroupBox {
                keyRow(key: "⌘K", title: "Instant Search", subtitle: "Filter by title, artist, source, folder or #tag")
                keyRow(key: "≡", title: "Drag to Reorder", subtitle: "Grab any row in Spotlight to rearrange your stash or Up Next")
                keyRow(key: "↵", title: "Keyboard First", subtitle: "↵ Play · ⌘↵ Play Next · ⌫ Delete", isLast: true)
            }
        case .ready:
            SettingsGroupBox {
                keyRow(key: "⌘⇧V", title: "Quick-Paste URL", subtitle: "Stash any copied link from any app")
                keyRow(key: "⇄", title: "Two-Finger Swipe", subtitle: "Swipe left or right on the HUD to skip tracks")
                SettingsRow(title: "Launch at login") {
                    Toggle("", isOn: $launchAtLogin)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .focusEffectDisabled()
                        .onChange(of: launchAtLogin) { _, enabled in
                            if enabled { try? SMAppService.mainApp.register() } else { try? SMAppService.mainApp.unregister() }
                        }
                }
                SettingsRow(title: "Expand notch on hover", isLast: true) {
                    Toggle("", isOn: $hoverToExpand)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .focusEffectDisabled()
                }
            }
        }
    }

    private func sampleDragCard(_ sample: OnboardingSampleTrack) -> some View {
        let isAdded = stashedSampleIDs.contains(sample.id)
        let card = HStack(spacing: 11) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(LinearGradient(colors: sample.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(Image(systemName: sample.symbol).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white))
                .frame(width: 36, height: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(sample.title)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(MagnetiteColor.textPrimary)
                    .lineLimit(1)
                Text(isAdded ? "Stashed & ready in notch ✓" : sample.subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(isAdded ? MagnetiteColor.success : MagnetiteColor.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            SoftPillButton(title: isAdded ? "Added ✓" : "Try it") {
                triggerSample(sample)
            }
            .focusEffectDisabled()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(isAdded ? MagnetiteColor.success.opacity(0.08) : Color(red: 22 / 255, green: 22 / 255, blue: 29 / 255))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(isAdded ? MagnetiteColor.success.opacity(0.45) : Color.white.opacity(0.09), lineWidth: 1)
        )

        if let url = sample.url {
            return AnyView(card.draggable(url))
        }
        return AnyView(card)
    }

    private func triggerSample(_ sample: OnboardingSampleTrack) {
        guard let url = sample.url else { return }
        _ = withAnimation(MagnetiteMotion.snap) {
            stashedSampleIDs.insert(sample.id)
        }
        onTrySample(url)
    }

    private func guideRow(icon: String, tint: Color, title: String, subtitle: String, isLast: Bool = false) -> some View {
        HStack(spacing: 11) {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(tint.opacity(0.18))
                .overlay(Image(systemName: icon).font(.system(size: 11.5, weight: .semibold)).foregroundStyle(tint))
                .frame(width: 26, height: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(MagnetiteColor.textPrimary)
                Text(subtitle).font(.system(size: 11)).foregroundStyle(MagnetiteColor.textSecondary)
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .overlay(alignment: .bottom) {
            if !isLast { Rectangle().fill(Color.white.opacity(0.06)).frame(height: 0.5).padding(.leading, 51) }
        }
    }

    private func keyRow(key: String, title: String, subtitle: String, isLast: Bool = false) -> some View {
        HStack(spacing: 11) {
            KeycapBadge(text: key).frame(width: 38)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(MagnetiteColor.textPrimary)
                Text(subtitle).font(.system(size: 11)).foregroundStyle(MagnetiteColor.textSecondary)
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .overlay(alignment: .bottom) {
            if !isLast { Rectangle().fill(Color.white.opacity(0.06)).frame(height: 0.5).padding(.leading, 63) }
        }
    }
}

final class OnboardingWindowController {
    static let completedKey = "nmp.hasCompletedOnboarding"
    private var window: NSWindow?

    var shouldShowOnLaunch: Bool {
        !UserDefaults.standard.bool(forKey: Self.completedKey)
    }

    func show(onTrySample: @escaping (URL) -> Void, onFinish: @escaping () -> Void) {
        if window == nil {
            let view = OnboardingView(onTrySample: onTrySample) { [weak self] in
                UserDefaults.standard.set(true, forKey: Self.completedKey)
                self?.window?.close()
                self?.window = nil
                onFinish()
            }
            let win = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 680, height: 440),
                styleMask: [.titled, .closable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            win.title = "Welcome to Notch Player"
            win.titleVisibility = .hidden
            win.titlebarAppearsTransparent = true
            win.appearance = NSAppearance(named: .darkAqua)
            win.backgroundColor = NSColor(red: 13 / 255, green: 13 / 255, blue: 18 / 255, alpha: 1)
            win.level = .floating
            win.isReleasedWhenClosed = false
            let hosting = NSHostingView(rootView: view)
            hosting.safeAreaRegions = []
            win.contentView = hosting
            win.center()
            window = win
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
