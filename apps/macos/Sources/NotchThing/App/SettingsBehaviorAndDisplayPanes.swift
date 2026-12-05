import ServiceManagement
import SwiftUI

struct SettingsBehaviorPane: View {
    @AppStorage("nmp.mirrorExternal") private var mirrorExternal = true
    @AppStorage("nmp.twoFingerSwipe") private var twoFingerSwipe = true
    @AppStorage("nmp.hoverToExpand") private var hoverToExpand = true
    @AppStorage("nmp.closeSpotlightOnOutsideClick") private var closeSpotlightOnOutsideClick = true
    @AppStorage(NotchSettingsKey.hoverDelayMs) private var hoverDelayMs = NotchSettingsDefaults.hoverDelayMs
    @AppStorage(NotchSettingsKey.collapseDelayMs) private var collapseDelayMs = NotchSettingsDefaults.collapseDelayMs
    @AppStorage(NotchSettingsKey.hoverZone) private var hoverZone = NotchSettingsDefaults.hoverZone

    @Binding var launchAtLogin: Bool
    let axTrusted: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            SettingsSection(title: "Interaction") {
                SettingsGroupBox {
                    SettingsRow(title: "Expand on hover", subtitle: "When off, click the notch or press ⌥N to open") {
                        Toggle("Expand on hover", isOn: $hoverToExpand).labelsHidden().toggleStyle(.settingsSwitch).focusEffectDisabled()
                    }
                    SettingsSliderRow(
                        title: "Hover delay",
                        value: $hoverDelayMs,
                        range: 80...600,
                        step: 20,
                        unit: "ms",
                        defaultValue: NotchSettingsDefaults.hoverDelayMs
                    )
                        .disabled(!hoverToExpand)
                        .opacity(hoverToExpand ? 1 : 0.42)
                    SettingsRow(
                        title: "Hover trigger area",
                        subtitle: "Shrink collapsed hitbox to avoid browser tab hits"
                    ) {
                        SettingsSegmentedControl(
                            selection: $hoverZone,
                            options: [("full", "Full"), ("compact", "Compact"), ("topEdge", "Top Edge")]
                        )
                    }
                    .disabled(!hoverToExpand)
                    .opacity(hoverToExpand ? 1 : 0.42)
                    SettingsSliderRow(
                        title: "Collapse delay",
                        value: $collapseDelayMs,
                        range: 120...800,
                        step: 20,
                        unit: "ms",
                        defaultValue: NotchSettingsDefaults.collapseDelayMs
                    )
                        .disabled(!hoverToExpand)
                        .opacity(hoverToExpand ? 1 : 0.42)
                    SettingsRow(title: "Two-finger swipe to skip", subtitle: "Swipe left or right on the notch to switch tracks or tabs") {
                        Toggle("Two-finger swipe to skip", isOn: $twoFingerSwipe).labelsHidden().toggleStyle(.settingsSwitch).focusEffectDisabled()
                    }
                    SettingsRow(
                        title: "Global shortcuts & Direct Paste",
                        subtitle: axTrusted
                            ? "⌥N, Space, Enter (Direct Paste), ←/→, and ⌘⌫ are active"
                            : "Grant Accessibility permission for global ⌥N and Direct Paste (Enter)",
                        isLast: true
                    ) {
                        if axTrusted {
                            Label("Trusted", systemImage: "checkmark")
                                .font(.system(size: 12))
                                .foregroundStyle(SettingsPalette.muted)
                        } else {
                            SettingsSecondaryPill(title: "Enable…") {
                                GlobalShortcutManager.requestAccessibilityPermission()
                            }
                            .focusEffectDisabled()
                        }
                    }
                }
            }

            SettingsSection(title: "System") {
                SettingsGroupBox {
                    SettingsRow(title: "Launch at login", subtitle: "Start NotchThing automatically when you sign in") {
                        Toggle("Launch at login", isOn: $launchAtLogin)
                            .labelsHidden()
                            .toggleStyle(.settingsSwitch)
                            .focusEffectDisabled()
                            .onChange(of: launchAtLogin) { _, enabled in
                                if enabled { try? SMAppService.mainApp.register() } else { try? SMAppService.mainApp.unregister() }
                            }
                    }
                    SettingsRow(
                        title: "Close quick search on outside click",
                        subtitle: "Dismisses the quick search palette when clicking another window"
                    ) {
                        Toggle("Close quick search on outside click", isOn: $closeSpotlightOnOutsideClick).labelsHidden().toggleStyle(.settingsSwitch).focusEffectDisabled()
                    }
                    SettingsRow(
                        title: "Mirror system Now Playing",
                        subtitle: "Show audio playing from Apple Music, Spotify, or browsers",
                        isLast: true
                    ) {
                        Toggle("Mirror system Now Playing", isOn: $mirrorExternal).labelsHidden().toggleStyle(.settingsSwitch).focusEffectDisabled()
                    }
                }
            }
        }
    }
}

struct SettingsDisplayPane: View {
    @AppStorage(NotchSettingsKey.notchStyle) private var notchStyle = NotchSettingsDefaults.notchStyle
    @AppStorage(NotchSettingsKey.displayPlacement) private var displayPlacement = NotchSettingsDefaults.displayPlacement
    @AppStorage(NotchSettingsKey.pillAlignment) private var pillAlignment = NotchSettingsDefaults.pillAlignment
    @AppStorage(NotchSettingsKey.horizontalOffset) private var horizontalOffset = NotchSettingsDefaults.horizontalOffset
    @AppStorage(NotchSettingsKey.hideInFullScreen) private var hideInFullScreen = NotchSettingsDefaults.hideInFullScreen
    @AppStorage(NotchSettingsKey.hideInScreenShare) private var hideInScreenShare = NotchSettingsDefaults.hideInScreenShare

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            SettingsSection(title: "Display Placement") {
                SettingsGroupBox {
                    HStack(spacing: 10) {
                        SettingsVisualCard(label: "Primary Display", isSelected: displayPlacement == "primary") {
                            withAnimation(MagnetiteMotion.primitive) { displayPlacement = "primary" }
                        } thumbnail: {
                            Image(systemName: "display")
                                .font(.system(size: 18, weight: .light))
                                .foregroundStyle(.white.opacity(0.88))
                        }
                        SettingsVisualCard(label: "Follow Cursor", isSelected: displayPlacement == "cursor") {
                            withAnimation(MagnetiteMotion.primitive) { displayPlacement = "cursor" }
                        } thumbnail: {
                            Image(systemName: "cursorarrow.rays")
                                .font(.system(size: 17, weight: .light))
                                .foregroundStyle(.white.opacity(0.88))
                        }
                        SettingsVisualCard(label: "Built-in Display", isSelected: displayPlacement == "builtin") {
                            withAnimation(MagnetiteMotion.primitive) { displayPlacement = "builtin" }
                        } thumbnail: {
                            Image(systemName: "laptopcomputer")
                                .font(.system(size: 18, weight: .light))
                                .foregroundStyle(.white.opacity(0.88))
                        }
                    }
                    .padding(12)
                    .overlay(alignment: .bottom) {
                        SettingsRule().padding(.leading, 16)
                    }

                    SettingsRow(
                        title: "Floating pill alignment",
                        subtitle: notchStyle == "pill"
                            ? "Choose where the floating pill sits along the top edge"
                            : "Only available when Collapsed Style is set to Floating Pill"
                    ) {
                        SettingsSegmentedControl(
                            selection: $pillAlignment,
                            options: [("left", "Left"), ("center", "Center"), ("right", "Right")]
                        )
                        .disabled(notchStyle != "pill")
                        .opacity(notchStyle == "pill" ? 1 : 0.42)
                    }
                    SettingsSliderRow(
                        title: "Horizontal offset",
                        isLast: true,
                        value: $horizontalOffset,
                        range: -360...360,
                        step: 8,
                        unit: "pt",
                        defaultValue: NotchSettingsDefaults.horizontalOffset,
                        subtitle: notchStyle == "notch"
                            ? "Disabled in Notch Hug mode to keep the hardware camera centered"
                            : "Shifts Floating Pill and external displays left or right"
                    )
                    .disabled(notchStyle == "notch")
                    .opacity(notchStyle == "notch" ? 0.42 : 1)
                }
            }

            SettingsSection(title: "Visibility & Privacy") {
                SettingsGroupBox {
                    SettingsRow(title: "Hide in full-screen apps", subtitle: "Automatically hides while watching video or presenting") {
                        Toggle("Hide in full-screen apps", isOn: $hideInFullScreen).labelsHidden().toggleStyle(.settingsSwitch).focusEffectDisabled()
                    }
                    SettingsRow(
                        title: "Hide during screen sharing",
                        subtitle: "Hides the notch during Zoom, Meet, and screen recordings",
                        isLast: true
                    ) {
                        Toggle("Hide during screen sharing", isOn: $hideInScreenShare).labelsHidden().toggleStyle(.settingsSwitch).focusEffectDisabled()
                    }
                }
            }
        }
        .onChange(of: displayPlacement) { _, _ in NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil) }
        .onChange(of: pillAlignment) { _, _ in NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil) }
        .onChange(of: horizontalOffset) { _, _ in NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil) }
        .onChange(of: hideInFullScreen) { _, _ in NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil) }
        .onChange(of: hideInScreenShare) { _, _ in NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil) }
    }
}
