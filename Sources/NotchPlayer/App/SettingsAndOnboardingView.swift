import ServiceManagement
import SwiftUI

struct SettingsAndLicenseView: View {
    let library: LibraryStore
    let licenseManager: LicenseManager
    let onExportJSON: () -> Void
    let onExportM3U: () -> Void

    @AppStorage("nmp.telemetryOptIn") private var telemetryOptIn = false
    @AppStorage("nmp.mirrorExternal") private var mirrorExternal = true
    @AppStorage("nmp.twoFingerSwipe") private var twoFingerSwipe = true
    @AppStorage("nmp.hoverToExpand") private var hoverToExpand = true
    @AppStorage("nmp.notchStyle") private var notchStyle = "auto"
    @AppStorage("nmp.closeSpotlightOnOutsideClick") private var closeSpotlightOnOutsideClick = true
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var licenseInput = ""
    @State private var licenseFeedback: String?

    var body: some View {
        TabView {
            generalTab.tabItem { Label("General", systemImage: "gearshape") }
            backupTab.tabItem { Label("Backup", systemImage: "externaldrive") }
            proTab.tabItem { Label("Pro License", systemImage: "star") }
        }
        .padding(20)
        .frame(width: 480, height: 320)
        .onAppear { launchAtLogin = SMAppService.mainApp.status == .enabled }
    }

    private var generalTab: some View {
        Form {
            Toggle("Launch at Login", isOn: $launchAtLogin)
                .onChange(of: launchAtLogin) { _, enabled in
                    if enabled {
                        try? SMAppService.mainApp.register()
                    } else {
                        try? SMAppService.mainApp.unregister()
                    }
                }
            Picker("Collapsed Style", selection: $notchStyle) {
                Text("Auto (Match Screen)").tag("auto")
                Text("Notch (iPhone X)").tag("notch")
                Text("Floating Pill").tag("pill")
            }
            Toggle("Expand Notch on Hover (off = click to open)", isOn: $hoverToExpand)
            Toggle("Close Spotlight when clicking outside", isOn: $closeSpotlightOnOutsideClick)
            Toggle("Mirror System Now Playing when Stash is Idle", isOn: $mirrorExternal)
            Toggle("Two-Finger Trackpad Swipe to Skip", isOn: $twoFingerSwipe)
            Toggle("Share anonymous error & source telemetry (no PII)", isOn: $telemetryOptIn)
        }
    }

    private var backupTab: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Library Portability")
                .font(MagnetiteFont.trackTitle)
            Text("Export your stashed tracks, folders, and tags to JSON or M3U anytime.")
                .font(MagnetiteFont.rowSub)
                .foregroundStyle(.secondary)
            HStack(spacing: 12) {
                Button("Export JSON Backup", action: onExportJSON)
                Button("Export M3U Playlist", action: onExportM3U)
            }
            Spacer()
        }
    }

    private var proTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            let proTitle = licenseManager.isProUnlocked
                ? "Pro Active (Lifetime)"
                : "Unlock Pro (Unlimited Tracks, Folders, Tags, Lyrics & Mini-Player)"
            Text(proTitle)
                .font(MagnetiteFont.trackTitle)
            HStack {
                TextField("NMP-XXXX-XXXX-XXXX", text: $licenseInput)
                    .textFieldStyle(.roundedBorder)
                Button("Activate") {
                    if licenseManager.activate(key: licenseInput) {
                        library.setPro(true)
                        licenseFeedback = "Pro activated."
                    } else {
                        licenseFeedback = "Invalid key (expected NMP-...)."
                    }
                }
            }
            if licenseManager.isProUnlocked {
                Button("Deactivate This Mac") {
                    licenseManager.deactivate()
                    library.setPro(false)
                    licenseFeedback = "Deactivated (existing tracks remain readable)."
                }
            }
            if let licenseFeedback {
                Text(licenseFeedback).font(MagnetiteFont.rowSub).foregroundStyle(.secondary)
            }
            Spacer()
        }
    }
}
