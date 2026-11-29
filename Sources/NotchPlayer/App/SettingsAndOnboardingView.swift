import ServiceManagement
import SwiftUI

private enum SettingsCategory: String, CaseIterable, Identifiable {
    case appearance = "Appearance"
    case behavior = "Behavior & Gestures"
    case display = "Display & Position"
    case backup = "Library & Backup"
    case pro = "Pro License"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .appearance: return "sparkles"
        case .behavior: return "bolt.fill"
        case .display: return "display"
        case .backup: return "externaldrive"
        case .pro: return "star.fill"
        }
    }

    var heading: String {
        switch self {
        case .appearance: return "Appearance & Notch Style"
        default: return rawValue
        }
    }
}

struct SettingsAndLicenseView: View {
    let library: LibraryStore
    let licenseManager: LicenseManager
    let onExportJSON: () -> Void
    let onExportM3U: () -> Void

    @AppStorage("nmp.telemetryOptIn") private var telemetryOptIn = false
    @AppStorage("nmp.mirrorExternal") private var mirrorExternal = true
    @AppStorage("nmp.twoFingerSwipe") private var twoFingerSwipe = true
    @AppStorage("nmp.hoverToExpand") private var hoverToExpand = true
    @AppStorage("nmp.closeSpotlightOnOutsideClick") private var closeSpotlightOnOutsideClick = true
    @AppStorage(NotchSettingsKey.hoverDelayMs) private var hoverDelayMs = NotchSettingsDefaults.hoverDelayMs
    @AppStorage(NotchSettingsKey.collapseDelayMs) private var collapseDelayMs = NotchSettingsDefaults.collapseDelayMs
    @AppStorage(NotchSettingsKey.displayPlacement) private var displayPlacement = NotchSettingsDefaults.displayPlacement
    @AppStorage(NotchSettingsKey.pillAlignment) private var pillAlignment = NotchSettingsDefaults.pillAlignment
    @AppStorage(NotchSettingsKey.hideInFullScreen) private var hideInFullScreen = NotchSettingsDefaults.hideInFullScreen

    @State private var selectedCategory: SettingsCategory = .appearance
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var licenseInput = ""
    @State private var licenseFeedback: String?

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider().overlay(Color.white.opacity(0.07))
            detailPane
        }
        .frame(width: 740, height: 580)
        .background(Color(red: 18 / 255, green: 18 / 255, blue: 24 / 255))
        .preferredColorScheme(.dark)
        .onAppear { launchAtLogin = SMAppService.mainApp.status == .enabled }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(SettingsCategory.allCases) { category in
                let isSelected = selectedCategory == category
                Button {
                    withAnimation(MagnetiteMotion.primitive) { selectedCategory = category }
                } label: {
                    HStack(spacing: 9) {
                        Image(systemName: category.icon)
                            .font(.system(size: 12, weight: .medium))
                            .frame(width: 16)
                            .foregroundStyle(isSelected ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
                        Text(category.rawValue)
                            .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                            .foregroundStyle(isSelected ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(isSelected ? Color.white.opacity(0.11) : .clear)
                    )
                }
                .buttonStyle(.plain)
            }
            Spacer()
            HStack {
                Text("Notch Player")
                Spacer()
                Text("\(library.tracks.count) tracks")
            }
            .font(MagnetiteFont.caption)
            .foregroundStyle(MagnetiteColor.textMuted)
            .padding(.horizontal, 8)
            .padding(.top, 8)
            .overlay(alignment: .top) { Rectangle().fill(Color.white.opacity(0.06)).frame(height: 0.5) }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 14)
        .frame(width: 194)
        .background(Color(red: 13 / 255, green: 13 / 255, blue: 18 / 255))
    }

    private var detailPane: some View {
        VStack(spacing: 0) {
            HStack {
                Text(selectedCategory.heading)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(MagnetiteColor.textPrimary)
                Spacer()
                if selectedCategory == .appearance {
                    SoftPillButton(title: "Reset Defaults") {
                        NotchSettingsDefaults.resetAppearance()
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 14)
            .overlay(alignment: .bottom) { Rectangle().fill(Color.white.opacity(0.06)).frame(height: 0.5) }

            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 16) {
                    switch selectedCategory {
                    case .appearance:
                        SettingsAppearancePane()
                    case .behavior:
                        behaviorPane
                    case .display:
                        displayPane
                    case .backup:
                        backupPane
                    case .pro:
                        proPane
                    }
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 16)
            }
        }
    }

    private var behaviorPane: some View {
        VStack(alignment: .leading, spacing: 16) {
            SettingsSection(title: "Notch Interaction Timing") {
                SettingsGroupBox {
                    SettingsRow(
                        title: "Expand Notch on Hover",
                        subtitle: "Turn off to require clicking the notch to open"
                    ) {
                        Toggle("", isOn: $hoverToExpand).labelsHidden().toggleStyle(.switch)
                    }
                    SettingsSliderRow(
                        title: "Hover Expand Delay",
                        subtitle: "Prevents accidental opens when crossing the menu bar",
                        value: $hoverDelayMs,
                        range: 80...600,
                        step: 20,
                        unit: "ms"
                    )
                    SettingsSliderRow(
                        title: "Collapse Grace Delay",
                        subtitle: "Wait time after cursor leaves HUD before collapsing",
                        value: $collapseDelayMs,
                        range: 120...800,
                        step: 20,
                        unit: "ms"
                    )
                    SettingsRow(
                        title: "Two-Finger Swipe to Skip",
                        subtitle: "Swipe left/right on expanded HUD to skip tracks"
                    ) {
                        Toggle("", isOn: $twoFingerSwipe).labelsHidden().toggleStyle(.switch)
                    }
                }
            }

            SettingsSection(title: "System & Spotlight") {
                SettingsGroupBox {
                    SettingsRow(
                        title: "Launch at Login",
                        subtitle: "Start Notch Player automatically with macOS"
                    ) {
                        Toggle("", isOn: $launchAtLogin)
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .onChange(of: launchAtLogin) { _, enabled in
                                if enabled { try? SMAppService.mainApp.register() } else { try? SMAppService.mainApp.unregister() }
                            }
                    }
                    SettingsRow(
                        title: "Close Spotlight on Outside Click",
                        subtitle: "Dismiss ⌘K overlay when clicking another window"
                    ) {
                        Toggle("", isOn: $closeSpotlightOnOutsideClick).labelsHidden().toggleStyle(.switch)
                    }
                    SettingsRow(
                        title: "Mirror System Now Playing",
                        subtitle: "Show Apple Music, Spotify, or browser media when idle"
                    ) {
                        Toggle("", isOn: $mirrorExternal).labelsHidden().toggleStyle(.switch)
                    }
                    SettingsRow(
                        title: "Anonymous Error Telemetry",
                        subtitle: "Share non-identifying crash & source diagnostics (no PII)"
                    ) {
                        Toggle("", isOn: $telemetryOptIn).labelsHidden().toggleStyle(.switch)
                    }
                }
            }
        }
    }

    private var displayPane: some View {
        SettingsSection(title: "Multi-Display & Full-Screen") {
            SettingsGroupBox {
                SettingsRow(
                    title: "Display Placement",
                    subtitle: "Choose which monitor hosts the notch player"
                ) {
                    SettingsSegmentedControl(
                        selection: $displayPlacement,
                        options: [("primary", "Primary"), ("cursor", "Follow Cursor"), ("builtin", "Built-in")]
                    )
                }
                SettingsRow(
                    title: "Horizontal Alignment (Pill)",
                    subtitle: "Pin floating pill to left, center, or right of menu bar"
                ) {
                    SettingsSegmentedControl(
                        selection: $pillAlignment,
                        options: [("left", "Left"), ("center", "Center"), ("right", "Right")]
                    )
                }
                SettingsRow(
                    title: "Hide in Full-Screen Apps",
                    subtitle: "Step aside automatically during full-screen video or games"
                ) {
                    Toggle("", isOn: $hideInFullScreen).labelsHidden().toggleStyle(.switch)
                }
            }
        }
        .onChange(of: displayPlacement) { _, _ in NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil) }
        .onChange(of: pillAlignment) { _, _ in NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil) }
        .onChange(of: hideInFullScreen) { _, _ in NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil) }
    }

    private var backupPane: some View {
        SettingsSection(title: "Library Portability") {
            SettingsGroupBox {
                SettingsRow(
                    title: "Export Stash & Playlists",
                    subtitle: "Save your \(library.tracks.count) tracks, folders, tags, and custom order."
                ) {
                    HStack(spacing: 8) {
                        PrimaryPillButton(title: "Export JSON", action: onExportJSON)
                        SoftPillButton(title: "Export M3U", action: onExportM3U)
                    }
                }
            }
        }
    }

    private var proPane: some View {
        SettingsSection(title: "License") {
            SettingsGroupBox {
                VStack(alignment: .leading, spacing: 12) {
                    Text(licenseManager.isProUnlocked
                         ? "Pro Active (Lifetime)"
                         : "Unlock Pro — Unlimited Tracks, Folders, Tags, Lyrics & Mini-Player")
                        .font(MagnetiteFont.trackTitle)
                        .foregroundStyle(MagnetiteColor.textPrimary)
                    HStack(spacing: 8) {
                        TextField("NMP-XXXX-XXXX-XXXX", text: $licenseInput)
                            .textFieldStyle(.roundedBorder)
                        PrimaryPillButton(title: "Activate") {
                            if licenseManager.activate(key: licenseInput) {
                                library.setPro(true)
                                licenseFeedback = "Pro activated."
                            } else {
                                licenseFeedback = "Invalid key (expected NMP-...)."
                            }
                        }
                    }
                    if licenseManager.isProUnlocked {
                        SoftPillButton(title: "Deactivate This Mac") {
                            licenseManager.deactivate()
                            library.setPro(false)
                            licenseFeedback = "Deactivated (existing tracks remain readable)."
                        }
                    }
                    if let licenseFeedback {
                        Text(licenseFeedback).font(MagnetiteFont.rowSub).foregroundStyle(MagnetiteColor.textSecondary)
                    }
                }
                .padding(14)
            }
        }
    }
}
