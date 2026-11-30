import AppKit
import ServiceManagement
import SwiftUI

private struct OnboardingPluginChoice: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let isCore: Bool
}

struct OnboardingView: View {
    let pluginRuntime: PluginRuntimeCoordinator
    let onTrySample: (URL) -> Void
    let onFinish: () -> Void

    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    private let choices: [OnboardingPluginChoice] = [
        OnboardingPluginChoice(id: PluginRuntimeCoordinator.musicPluginId, title: "Music Stash", subtitle: "Drop YouTube, Spotify & local audio", icon: "music.note", isCore: false),
        OnboardingPluginChoice(id: "com.notchthing.focus-timer", title: "Focus Timer", subtitle: "Pomodoro countdown beside the notch", icon: "timer", isCore: false),
        OnboardingPluginChoice(id: "com.notchthing.file-shelf", title: "File Shelf", subtitle: "Stash & drag files out anywhere", icon: "tray.and.arrow.down", isCore: false),
        OnboardingPluginChoice(id: "com.notchthing.agent-monitor", title: "AI Agent Monitor", subtitle: "Live Claude / Codex status via MCP", icon: "sparkles", isCore: false)
    ]

    private var activeCount: Int {
        choices.filter { pluginRuntime.isPluginEnabled($0.id) }.count
    }

    var body: some View {
        HStack(spacing: 0) {
            leftChooser
            rightPreview
        }
        .frame(width: 680, height: 440)
        .background(Color(red: 14 / 255, green: 14 / 255, blue: 19 / 255))
        .ignoresSafeArea(.container, edges: .top)
        .preferredColorScheme(.dark)
        .focusEffectDisabled()
    }

    private var leftChooser: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Pick what lives in your notch")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(MagnetiteColor.textPrimary)
                Text("Disabled plugins use 0% CPU. You can add more anytime from the open registry.")
                    .font(.system(size: 12))
                    .foregroundStyle(MagnetiteColor.textSecondary)
            }

            VStack(spacing: 8) {
                ForEach(choices) { item in
                    pluginToggleRow(item)
                }
            }

            HStack {
                Text("Launch at login")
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

            Spacer()

            PrimaryPillButton(title: "Start Using NotchThing →") {
                onFinish()
            }
            .frame(maxWidth: .infinity)
            .focusEffectDisabled()
        }
        .padding(.top, 42)
        .padding(.horizontal, 24)
        .padding(.bottom, 22)
        .frame(width: 356)
        .overlay(alignment: .trailing) {
            Rectangle().fill(Color.white.opacity(0.07)).frame(width: 0.75)
        }
    }

    private func pluginToggleRow(_ item: OnboardingPluginChoice) -> some View {
        let isOn = pluginRuntime.isPluginEnabled(item.id)
        return Button {
            guard !item.isCore else { return }
            withAnimation(MagnetiteMotion.subviewSlide) {
                pluginRuntime.setPluginEnabled(item.id, enabled: !isOn)
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: item.icon)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(isOn ? Color.white : MagnetiteColor.textMuted)
                    .frame(width: 26, height: 26)
                    .background(Color.white.opacity(isOn ? 0.12 : 0.05), in: RoundedRectangle(cornerRadius: 7, style: .continuous))

                VStack(alignment: .leading, spacing: 1) {
                    Text(item.title)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(MagnetiteColor.textPrimary)
                    Text(item.subtitle)
                        .font(.system(size: 10.5))
                        .foregroundStyle(MagnetiteColor.textMuted)
                }

                Spacer()

                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 15))
                    .foregroundStyle(isOn ? MagnetiteColor.equalizerGreen : Color.white.opacity(0.22))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(Color.white.opacity(isOn ? 0.08 : 0.035))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(Color.white.opacity(isOn ? 0.18 : 0.06), lineWidth: 0.75)
            )
            .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.985))
        .focusEffectDisabled()
    }

    private var rightPreview: some View {
        VStack(spacing: 16) {
            ZStack(alignment: .top) {
                LinearGradient(
                    colors: [
                        Color(red: 39 / 255, green: 53 / 255, blue: 73 / 255),
                        Color(red: 84 / 255, green: 102 / 255, blue: 122 / 255),
                        Color(red: 184 / 255, green: 156 / 255, blue: 134 / 255)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .frame(height: 200)
                .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))

                VStack(spacing: 8) {
                    HStack(spacing: 4) {
                        ForEach(choices.filter { pluginRuntime.isPluginEnabled($0.id) }) { item in
                            Image(systemName: item.icon)
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3.5)
                                .background(Color.white.opacity(0.14), in: Capsule())
                        }
                    }
                    Text("\(activeCount) active · Smart Priority")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(MagnetiteColor.textMuted)
                }
                .padding(.horizontal, 14)
                .padding(.top, 10)
                .padding(.bottom, 12)
                .background(Color(red: 5 / 255, green: 5 / 255, blue: 7 / 255))
                .clipShape(NotchEarShape(topEarRadius: 8, bottomRadius: 15))
                .shadow(color: .black.opacity(0.45), radius: 14, y: 6)
            }

            VStack(spacing: 8) {
                Text("Hover your MacBook notch anytime or press ⌘K")
                    .font(.system(size: 11.5))
                    .foregroundStyle(MagnetiteColor.textSecondary)
                    .multilineTextAlignment(.center)

                if let sampleURL = URL(string: "https://www.youtube.com/watch?v=HjdwKU5z8zk") {
                    SoftPillButton(title: "Try a Sample Track") {
                        onTrySample(sampleURL)
                    }
                    .focusEffectDisabled()
                }
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 10 / 255, green: 10 / 255, blue: 14 / 255))
    }
}

final class OnboardingWindowController {
    private var window: NSWindow?
    private let seenKey = "nt.onboardingV2Seen"

    var shouldShowOnLaunch: Bool {
        !UserDefaults.standard.bool(forKey: seenKey)
    }

    func show(
        pluginRuntime: PluginRuntimeCoordinator,
        onTrySample: @escaping (URL) -> Void,
        onFinish: @escaping () -> Void
    ) {
        if window == nil {
            let root = OnboardingView(
                pluginRuntime: pluginRuntime,
                onTrySample: onTrySample,
                onFinish: { [weak self] in
                    UserDefaults.standard.set(true, forKey: self?.seenKey ?? "nt.onboardingV2Seen")
                    self?.window?.close()
                    onFinish()
                }
            )
            let win = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 680, height: 440),
                styleMask: [.titled, .closable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            win.title = "Welcome to NotchThing"
            win.titleVisibility = .hidden
            win.titlebarAppearsTransparent = true
            win.appearance = NSAppearance(named: .darkAqua)
            win.backgroundColor = NSColor(red: 14 / 255, green: 14 / 255, blue: 19 / 255, alpha: 1)
            win.isReleasedWhenClosed = false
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
