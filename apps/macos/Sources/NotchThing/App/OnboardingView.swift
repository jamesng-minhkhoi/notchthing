import AppKit
import ServiceManagement
import SwiftUI

/// Onboarding steps 1–2: a Settings-style setup window (plugins, then shape + Open at login).
/// Steps 3–5 continue on the real notch (`OnboardingTour`). Built only from Settings parts.
struct OnboardingView: View {
    let pluginRuntime: PluginRuntimeCoordinator
    let onSkipTour: () -> Void
    let onStartTour: () -> Void

    @AppStorage(NotchSettingsKey.notchStyle) private var notchStyle = NotchSettingsDefaults.notchStyle
    @State private var step = 1
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    static let size = CGSize(width: 780, height: 620)

    /// Official catalogue only: onboarding never lists community plugins.
    private var entries: [RegistryEntry] {
        pluginRuntime.registryEntries.filter { $0.official == true || $0.builtIn == true }
    }

    var body: some View {
        HStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                column
                    .id(step)
                    .transition(MagnetiteMotion.silkContentTransition)
            }
            .frame(width: 404, alignment: .topLeading)
            .frame(maxHeight: .infinity, alignment: .topLeading)
            OnboardingSetupStage(step: step, isPill: notchStyle == "pill", pluginRuntime: pluginRuntime, entries: entries)
                .padding([.top, .bottom, .trailing], 12)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .background(SettingsPalette.paper)
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
        .focusEffectDisabled()
    }

    private func go(to next: Int) {
        withAnimation(MagnetiteMotion.subviewSlide) { step = next }
    }

    // MARK: - Column

    private var column: some View {
        VStack(alignment: .leading, spacing: 0) {
            if step == 1 {
                Image(nsImage: AppIconManager.logo)
                    .resizable().interpolation(.high)
                    .frame(width: 64, height: 64)
                    .padding(.leading, -4)
                    .padding(.bottom, 14)
                    .accessibilityLabel("NotchThing")
                    .modifier(SettingsTextsReveal(line: 0))
            }
            Text("\(step) / 5")
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(SettingsPalette.muted)
                .padding(.bottom, 10)
                .accessibilityLabel("Step \(step) of 5")
                .modifier(SettingsTextsReveal(line: 0))
            heading(step == 1 ? ("Welcome to NotchThing.", "Pick the plugins you want.")
                              : ("Choose a shape.", "Change it anytime in Appearance."))
            Group {
                if step == 1 { pluginList } else { shapeAndStartup }
            }
            .padding(.top, 18)
            .modifier(SettingsTextsReveal(line: 3))
            Spacer(minLength: 12)
            footer
        }
        .padding(.top, 44)
        .padding(.horizontal, 24)
        .padding(.bottom, 20)
    }

    private func heading(_ lines: (String, String)) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(lines.0).foregroundStyle(SettingsPalette.ink).modifier(SettingsTextsReveal(line: 1))
            Text(lines.1).foregroundStyle(SettingsPalette.inkSoft).modifier(SettingsTextsReveal(line: 2))
        }
        .font(.system(size: 21, weight: .medium))
        .tracking(-0.315)
        .lineSpacing(3)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder private var footer: some View {
        HStack(spacing: 8) {
            if step == 1 {
                Spacer()
                SettingsPrimaryPill(title: "Continue") { go(to: 2) }
                    .keyboardShortcut(.defaultAction)
            } else {
                Button("Skip tour", action: onSkipTour)
                    .buttonStyle(.plain)
                    .font(.system(size: 12))
                    .foregroundStyle(SettingsPalette.muted)
                Spacer()
                SettingsSecondaryPill(title: "Back") { go(to: 1) }
                SettingsPrimaryPill(title: "Show me around", action: onStartTour)
                    .keyboardShortcut(.defaultAction)
            }
        }
    }

    // MARK: - Step 1

    private var pluginList: some View {
        ScrollView(.vertical, showsIndicators: false) {
            SettingsGroupBox {
                ForEach(Array(entries.enumerated()), id: \.element.id) { idx, entry in
                    pluginRow(entry, isLast: idx == entries.count - 1)
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private func pluginRow(_ entry: RegistryEntry, isLast: Bool) -> some View {
        let enabled = Binding(
            get: { pluginRuntime.isPluginEnabled(entry.id) },
            set: { on in withAnimation(MagnetiteMotion.morph) { pluginRuntime.setPluginEnabled(entry.id, enabled: on) } }
        )
        return OnboardingRow(symbol: pluginRuntime.manifestForOptions(entry: entry)?.icon ?? "puzzlepiece.extension",
                             title: entry.name, subtitle: entry.description, isLast: isLast) {
            SettingsSwitch(label: entry.name, isOn: enabled)
        }
    }

    // MARK: - Step 2

    private var shapeAndStartup: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 8) {
                shapeOption(id: "auto", name: "Notch", detail: "Hugs the camera. Best on a MacBook.")
                shapeOption(id: "pill", name: "Floating pill", detail: "Sits under the menu bar on any display.")
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Notch shape")
            Text("Startup")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(SettingsPalette.muted)
                .padding(.horizontal, 16)
                .padding(.top, 24)
                .padding(.bottom, 8)
            SettingsGroupBox {
                OnboardingRow(symbol: "power", title: "Open at login", subtitle: "Recommended", isLast: true) {
                    SettingsSwitch(label: "Open at login", isOn: $launchAtLogin)
                }
            }
            .onChange(of: launchAtLogin) { _, on in
                if on { try? SMAppService.mainApp.register() } else { try? SMAppService.mainApp.unregister() }
            }
        }
    }

    private func shapeOption(id: String, name: String, detail: String) -> some View {
        let selected = (notchStyle == "pill") == (id == "pill")
        return Button {
            guard !selected else { return }
            withAnimation(MagnetiteMotion.snap) { notchStyle = id }
            NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil)
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(name).font(.system(size: 13, weight: .medium)).foregroundStyle(SettingsPalette.ink)
                    Text(detail).font(.system(size: 12)).foregroundStyle(SettingsPalette.muted)
                }
                Spacer()
                Circle()
                    .fill(selected ? SettingsPalette.ink : SettingsPalette.controlTrack)
                    .frame(width: 18, height: 18)
                    .overlay { if selected { Circle().fill(SettingsPalette.paper).frame(width: 7, height: 7) } }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(selected ? SettingsPalette.tile : SettingsPalette.card))
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.985))
        .focusEffectDisabled()
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

/// 48pt row as in `SettingsPluginRow`: 28pt tile, name + inline muted description, trailing control.
struct OnboardingRow<Control: View>: View {
    let symbol: String
    let title: String
    let subtitle: String
    let isLast: Bool
    @ViewBuilder let control: () -> Control

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(SettingsPalette.tile)
                .frame(width: 28, height: 28)
                .overlay(Image(systemName: symbol).font(.system(size: 13, weight: .medium)).foregroundStyle(SettingsPalette.ink))
                .accessibilityHidden(true)
            HStack(spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(title).font(.system(size: 13, weight: .medium)).foregroundStyle(SettingsPalette.ink)
                        .lineLimit(1).layoutPriority(1)
                    Text(subtitle).font(.system(size: 12)).foregroundStyle(SettingsPalette.muted)
                        .lineLimit(1).truncationMode(.tail).help(subtitle)
                }
                Spacer(minLength: 8)
                control()
            }
            .frame(height: 48)
            .overlay(alignment: .bottom) { if !isLast { SettingsRule() } }
        }
        .padding(.horizontal, 16)
    }
}
