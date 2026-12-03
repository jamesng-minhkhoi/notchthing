import AppKit
import ServiceManagement
import SwiftUI

private struct OnboardingAppChoice: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color
}

struct OnboardingView: View {
    let pluginRuntime: PluginRuntimeCoordinator
    let onTrySample: (URL) -> Void
    let onFinish: () -> Void

    @AppStorage(NotchSettingsKey.notchStyle) private var notchStyle = NotchSettingsDefaults.notchStyle
    @State private var step = 0
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var axTrusted = GlobalShortcutManager.isAccessibilityTrusted

    private var choices: [OnboardingAppChoice] {
        pluginRuntime.registryEntries.map { entry in
            let manifest = pluginRuntime.host.manifests.first(where: { $0.id == entry.id })
            return OnboardingAppChoice(
                id: entry.id,
                title: manifest?.name ?? entry.name,
                subtitle: manifest?.description ?? entry.description,
                icon: manifest?.icon ?? "puzzlepiece.extension.fill",
                tint: SettingsNotchPreviewCard.accentColor(for: entry.id)
            )
        }
    }

    private var activeChoices: [OnboardingAppChoice] {
        choices.filter { pluginRuntime.isPluginEnabled($0.id) }
    }

    var body: some View {
        HStack(spacing: 0) {
            leftStepper
            rightPreview
        }
        .frame(width: 720, height: 470)
        .background(Color(red: 14 / 255, green: 14 / 255, blue: 19 / 255))
        .ignoresSafeArea(.container, edges: .top)
        .preferredColorScheme(.dark)
        .focusEffectDisabled()
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            axTrusted = GlobalShortcutManager.isAccessibilityTrusted
        }
    }

    private var leftStepper: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { idx in
                    Capsule(style: .continuous)
                        .fill(idx == step ? Color.white : (idx < step ? MagnetiteColor.equalizerGreen : Color.white.opacity(0.20)))
                        .frame(width: idx == step ? 20 : 6, height: 6)
                        .onTapGesture { withAnimation(MagnetiteMotion.morph) { step = idx } }
                }
            }
            .padding(.bottom, 14)

            Text(stepTitle)
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(MagnetiteColor.textPrimary)
                .padding(.bottom, 4)

            Text(stepSubtitle)
                .font(.system(size: 12))
                .foregroundStyle(MagnetiteColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 16)

            Group {
                if step == 0 {
                    appsStepContent
                } else if step == 1 {
                    styleStepContent
                } else {
                    gesturesStepContent
                }
            }
            .transition(.opacity.combined(with: .scale(scale: 0.98)))

            Spacer(minLength: 10)

            HStack(spacing: 10) {
                if step > 0 {
                    SoftPillButton(title: "Back") {
                        withAnimation(MagnetiteMotion.morph) { step -= 1 }
                    }
                    .focusEffectDisabled()
                }
                PrimaryPillButton(title: step < 2 ? "Continue →" : "Start Using NotchThing →") {
                    if step < 2 {
                        withAnimation(MagnetiteMotion.morph) { step += 1 }
                    } else {
                        onFinish()
                    }
                }
                .frame(maxWidth: .infinity)
                .focusEffectDisabled()
            }
        }
        .padding(.top, 44)
        .padding(.horizontal, 26)
        .padding(.bottom, 22)
        .frame(width: 368)
        .overlay(alignment: .trailing) {
            Rectangle().fill(Color.white.opacity(0.07)).frame(width: 0.75)
        }
        .animation(MagnetiteMotion.morph, value: step)
    }

    private var stepTitle: String {
        switch step {
        case 0: return "Pick your Notch Apps"
        case 1: return "Choose your style"
        default: return "Three ways to use it"
        }
    }

    private var stepSubtitle: String {
        switch step {
        case 0: return "Choose what lives at the top of your screen. You can turn apps on or off anytime in Settings."
        case 1: return "Match your MacBook camera notch, or float a clean pill below the menu bar."
        default: return "Hover, use HUD keyboard shortcuts, or drop files & links onto the notch."
        }
    }

    private var appsStepContent: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 7) {
                ForEach(choices) { item in
                    let isOn = pluginRuntime.isPluginEnabled(item.id)
                    Button {
                        withAnimation(MagnetiteMotion.morph) {
                            pluginRuntime.setPluginEnabled(item.id, enabled: !isOn)
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: item.icon)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(isOn ? item.tint : MagnetiteColor.textMuted)
                                .frame(width: 28, height: 28)
                                .background(item.tint.opacity(isOn ? 0.16 : 0.05), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(item.title).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(MagnetiteColor.textPrimary)
                                Text(item.subtitle).font(.system(size: 10.5)).foregroundStyle(MagnetiteColor.textMuted).lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 15))
                                .foregroundStyle(isOn ? MagnetiteColor.equalizerGreen : Color.white.opacity(0.22))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(Color.white.opacity(isOn ? 0.08 : 0.035), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Color.white.opacity(isOn ? 0.18 : 0.06), lineWidth: 0.75))
                        .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                    .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.985))
                    .focusEffectDisabled()
                }
            }
        }
        .frame(maxHeight: 270)
    }

    private var styleStepContent: some View {
        VStack(spacing: 10) {
            styleChoiceCard(
                id: "auto",
                title: "Notch (Recommended)",
                subtitle: "Blends seamlessly into your MacBook camera bezel and expands smoothly when hovered.",
                selected: notchStyle != "pill"
            )
            styleChoiceCard(
                id: "pill",
                title: "Floating Pill",
                subtitle: "Floats cleanly below the menu bar — great for external monitors or non-notch Macs.",
                selected: notchStyle == "pill"
            )
        }
    }

    private func styleChoiceCard(id: String, title: String, subtitle: String, selected: Bool) -> some View {
        Button {
            withAnimation(MagnetiteMotion.morph) {
                notchStyle = id
                NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil)
            }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(MagnetiteColor.textPrimary)
                    Spacer()
                    if selected {
                        Text("Selected").font(.system(size: 10.5, weight: .semibold)).foregroundStyle(MagnetiteColor.equalizerGreen)
                    }
                }
                Text(subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(MagnetiteColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(selected ? 0.10 : 0.04), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(selected ? Color.white : Color.white.opacity(0.08), lineWidth: selected ? 1 : 0.75))
            .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.985))
        .focusEffectDisabled()
    }

    private var gesturesStepContent: some View {
        VStack(spacing: 8) {
            gestureTip(icon: "keyboard", title: "Hover or press ⌥N", detail: "Opens Overview from any app. Use ← →, Space (Quick Look), Enter (Paste), ⌘⌫ inside.")
            gestureTip(icon: "arrow.left.and.right", title: "Tap or drag the top strip", detail: "Switch apps, or click ‹ to expand the full strip.")
            gestureTip(icon: "tray.and.arrow.down.fill", title: "Drop files, text, or links", detail: "Smart Drop Router routes items straight to the compatible app.")
            HStack {
                Text("Accessibility (⌥N & Direct Paste)")
                    .font(.system(size: 12))
                    .foregroundStyle(MagnetiteColor.textSecondary)
                Spacer()
                if axTrusted {
                    Text("Granted")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(MagnetiteColor.equalizerGreen)
                } else {
                    SoftPillButton(title: "Enable…") {
                        GlobalShortcutManager.requestAccessibilityPermission()
                        axTrusted = GlobalShortcutManager.isAccessibilityTrusted
                    }
                    .focusEffectDisabled()
                }
            }
            .padding(.top, 4)
            HStack {
                Text("Start NotchThing at login")
                    .font(.system(size: 12))
                    .foregroundStyle(MagnetiteColor.textSecondary)
                Spacer()
                Toggle("", isOn: $launchAtLogin)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .focusEffectDisabled()
                    .onChange(of: launchAtLogin) { _, enabled in
                        if enabled { try? SMAppService.mainApp.register() } else { try? SMAppService.mainApp.unregister() }
                    }
            }
            .padding(.top, 2)
        }
    }

    private func gestureTip(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 12, weight: .semibold)).foregroundStyle(MagnetiteColor.textPrimary)
                Text(detail).font(.system(size: 10.5)).foregroundStyle(MagnetiteColor.textMuted).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Color.white.opacity(0.07), lineWidth: 0.5))
    }

    private var rightPreview: some View {
        let isPillPreview = step == 1 && notchStyle == "pill"
        let isCollapsedPreview = step == 1
        let morph = NotchMorphShape(
            topEarRadius: isPillPreview ? 0 : 8,
            topCornerRadius: isPillPreview ? 14 : 0,
            bottomRadius: isPillPreview ? 14 : (isCollapsedPreview ? 12 : 16)
        )

        return VStack(spacing: 16) {
            ZStack(alignment: .top) {
                LinearGradient(
                    colors: [
                        Color(red: 37 / 255, green: 52 / 255, blue: 75 / 255),
                        Color(red: 77 / 255, green: 98 / 255, blue: 122 / 255),
                        Color(red: 168 / 255, green: 143 / 255, blue: 122 / 255)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .frame(height: 226)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                Group {
                    if isCollapsedPreview {
                        miniCollapsedPreview(isPill: isPillPreview)
                    } else {
                        miniOverviewPreview
                    }
                }
                .background(Color(red: 4 / 255, green: 4 / 255, blue: 6 / 255))
                .clipShape(morph)
                .overlay(morph.stroke(Color.white.opacity(0.14), lineWidth: 0.75))
                .padding(.top, isPillPreview ? 12 : 0)
                .shadow(color: .black.opacity(0.55), radius: 14, y: 6)
                .animation(MagnetiteMotion.morph, value: step)
                .animation(MagnetiteMotion.morph, value: notchStyle)
            }

            VStack(spacing: 8) {
                Text(rightCaption)
                    .font(.system(size: 11.5))
                    .foregroundStyle(MagnetiteColor.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                if step == 2, let sampleURL = URL(string: "https://www.youtube.com/watch?v=HjdwKU5z8zk") {
                    SoftPillButton(title: "Try a Sample Track") {
                        onTrySample(sampleURL)
                    }
                    .focusEffectDisabled()
                }
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 9 / 255, green: 9 / 255, blue: 13 / 255))
    }

    private func miniCollapsedPreview(isPill: Bool) -> some View {
        let left = activeChoices.first
        let right = activeChoices.dropFirst().first ?? activeChoices.first
        return HStack {
            Image(systemName: left?.icon ?? "sparkles").font(.system(size: 10, weight: .bold)).foregroundStyle(left?.tint ?? MagnetiteColor.equalizerGreen)
            Spacer()
            Text(isPill ? "Floating Pill" : "Hugs Notch").font(.system(size: 9.5, weight: .medium)).foregroundStyle(Color.white.opacity(0.7))
            Spacer()
            Image(systemName: right?.icon ?? "timer").font(.system(size: 10, weight: .bold)).foregroundStyle(right?.tint ?? Color(red: 1, green: 159 / 255, blue: 10 / 255))
        }
        .padding(.horizontal, 12)
        .frame(width: 174, height: 28)
    }

    private var miniOverviewPreview: some View {
        let previewCards = Array(activeChoices.prefix(3))
        return VStack(spacing: 8) {
            HStack {
                Text("⊞ Overview")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2.5)
                    .background(Color.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 5))
                Spacer()
                HStack(spacing: 5) {
                    ForEach(activeChoices) { item in
                        Image(systemName: item.icon)
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.75))
                    }
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 2.5)
                .background(Color.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 6))
            }
            HStack(spacing: 5) {
                ForEach(previewCards) { item in
                    let shortTitle = item.title.components(separatedBy: " ").first ?? item.title
                    VStack(alignment: .leading) {
                        Image(systemName: item.icon)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(item.tint)
                        Spacer()
                        Text(shortTitle)
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .padding(7)
                    .frame(maxWidth: .infinity, minHeight: 62, maxHeight: 62, alignment: .topLeading)
                    .background(Color(red: 14 / 255, green: 14 / 255, blue: 18 / 255), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Color.white.opacity(0.09), lineWidth: 0.5))
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .frame(width: 282)
    }

    private var rightCaption: String {
        switch step {
        case 0: return "\(activeChoices.count) apps ready in your Overview & quick-switch strip."
        case 1: return notchStyle == "pill"
            ? "Floats gently below your menu bar — snaps up smoothly when expanded."
            : "Anchored cleanly to your top bezel — morphs smoothly when hovered or via ⌥N."
        default: return "Customize left & right notch slots anytime in Settings → Plugins."
        }
    }
}

final class OnboardingWindowController: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private let seenKey = "nt.onboardingV3Seen"

    var shouldShowOnLaunch: Bool {
        !UserDefaults.standard.bool(forKey: seenKey)
    }

    func windowWillClose(_ notification: Notification) {
        UserDefaults.standard.set(true, forKey: seenKey)
    }

    func show(pluginRuntime: PluginRuntimeCoordinator, onTrySample: @escaping (URL) -> Void, onFinish: @escaping () -> Void) {
        if window == nil {
            let root = OnboardingView(pluginRuntime: pluginRuntime, onTrySample: onTrySample) { [weak self] in
                UserDefaults.standard.set(true, forKey: self?.seenKey ?? "nt.onboardingV3Seen")
                self?.window?.close()
                onFinish()
            }
            let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 720, height: 470), styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
            win.title = "Welcome to NotchThing"
            win.titleVisibility = .hidden
            win.titlebarAppearsTransparent = true
            win.appearance = NSAppearance(named: .darkAqua)
            win.backgroundColor = NSColor(red: 14 / 255, green: 14 / 255, blue: 19 / 255, alpha: 1)
            win.isReleasedWhenClosed = false
            win.delegate = self
            win.level = .floating
            let hosting = NSHostingView(rootView: root)
            hosting.safeAreaRegions = []
            win.contentView = hosting
            win.center()
            window = win
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
