import SwiftUI

struct SettingsUpdatesSection: View {
    let updateManager: UpdateManager
    @AppStorage(AppIconManager.defaultsKey) private var iconChoice = AppIconChoice.paper.rawValue

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            SettingsSection(
                title: "Software Update",
                trailingText: updateManager.lastCheckedLabel,
                footnote: Edition.isAppStore
                    ? "Updates come through the App Store, with your other apps."
                    : "Signed with Apple Developer ID, notarized, and verified with EdDSA "
                    + "signatures. Background checks never interrupt playback."
            ) {
                SettingsGroupBox {
                    heroRow
                    if case .available(let version, let notes, let sizeLabel, let canSparkle, _) = updateManager.status {
                        availablePanel(version: version, notes: notes, sizeLabel: sizeLabel, canSparkleInstall: canSparkle)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
            }

            if !Edition.isAppStore { automaticUpdates }

            SettingsSection(title: "Privacy") {
                SettingsGroupBox {
                    SettingsRow(title: "Privacy policy", subtitle: "Your stuff stays on your Mac. See what goes online, and when.", isLast: true) {
                        SettingsSecondaryPill(title: "Open") {
                            if let url = URL(string: "https://notchthing.vercel.app/privacy") { NSWorkspace.shared.open(url) }
                        }
                    }
                }
            }
        }
        .animation(MagnetiteMotion.morph, value: updateManager.status)
    }

    private var automaticUpdates: some View {
        SettingsSection(title: "Automatic Updates") {
            SettingsGroupBox {
                SettingsRow(
                    title: "Check for updates automatically",
                    subtitle: "Checks quietly every 24 hours in the background"
                ) {
                    Toggle("Check for updates automatically", isOn: Bindable(updateManager).automaticallyChecksForUpdates)
                        .labelsHidden()
                        .toggleStyle(.settingsSwitch)
                        .focusEffectDisabled()
                }
                SettingsRow(
                    title: "Download updates automatically",
                    subtitle: "Downloads verified updates in the background for faster relaunch",
                    isLast: true
                ) {
                    Toggle("Download updates automatically", isOn: Bindable(updateManager).automaticallyDownloadsUpdates)
                        .labelsHidden()
                        .toggleStyle(.settingsSwitch)
                        .focusEffectDisabled()
                }
            }
        }
    }

    private var heroRow: some View {
        HStack(spacing: 12) {
            Image(nsImage: AppIconManager.logo)
                .resizable().interpolation(.high)
                .frame(width: 28, height: 28)
                .id(iconChoice)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(headlineText)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(SettingsPalette.ink)
                Text(subtitleText)
                    .font(.system(size: 12))
                    .foregroundStyle(SettingsPalette.muted)
            }

            Spacer(minLength: 8)

            trailingControl
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var headlineText: String {
        switch updateManager.status {
        case .idle: return "NotchThing \(updateManager.currentVersionLabel)"
        case .checking: return "Checking for updates…"
        case .upToDate: return "NotchThing is up to date"
        case .available(let version, _, _, _, _): return "NotchThing \(version) is available"
        case .error: return "Update check failed"
        }
    }

    private var subtitleText: String {
        switch updateManager.status {
        case .idle: return Edition.isAppStore ? "From the App Store" : "Click Check for Updates to look for newer signed releases."
        case .checking: return "Checking the signed release feed…"
        case .upToDate: return "Version \(updateManager.currentShortVersion) · You have the latest version."
        case .available: return "You are currently using version \(updateManager.currentShortVersion)."
        case .error(let msg): return msg
        }
    }

    @ViewBuilder
    private var trailingControl: some View {
        switch updateManager.status {
        case .checking:
            HStack(spacing: 7) {
                ProgressView().controlSize(.small)
                Text("Checking")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(SettingsPalette.muted)
            }
        case .available:
            Text("new")
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(SettingsPalette.muted)
        default:
            SettingsPrimaryPill(title: Edition.isAppStore ? "Open App Store" : "Check for Updates") {
                Task { await updateManager.checkForUpdatesInline() }
            }
            .focusEffectDisabled()
        }
    }

    private func availablePanel(
        version: String,
        notes: [String],
        sizeLabel: String?,
        canSparkleInstall: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            availablePanelHeader(version: version, sizeLabel: sizeLabel)

            if !notes.isEmpty {
                releaseNotesCard(notes)
            }

            if updateManager.isBundledApp && !canSparkleInstall {
                Text("Direct download required: build \(updateManager.currentBundleVersion) can’t update itself.")
                    .font(.system(size: 11))
                    .foregroundStyle(SettingsPalette.muted)
            }

            HStack {
                SettingsSecondaryPill(title: "Later") {
                    withAnimation(MagnetiteMotion.morph) { updateManager.status = .idle }
                }
                .focusEffectDisabled()
                Spacer()
                SettingsPrimaryPill(title: canSparkleInstall ? "Download & Install" : "Open Release Page") {
                    updateManager.installAvailableUpdate()
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .overlay(alignment: .top) { SettingsRule().padding(.leading, 16) }
    }

    private func availablePanelHeader(version: String, sizeLabel: String?) -> some View {
        HStack(spacing: 8) {
            Text("Version \(version)")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(SettingsPalette.ink)
            Text(sizeLabel.map { "EdDSA verified · \($0)" } ?? "EdDSA verified")
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(SettingsPalette.muted)
            Spacer()
        }
    }

    private func releaseNotesCard(_ notes: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(notes.prefix(5), id: \.self) { note in
                HStack(alignment: .top, spacing: 8) {
                    Text("•")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(SettingsPalette.muted)
                    Text(note)
                        .font(.system(size: 12))
                        .foregroundStyle(SettingsPalette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SettingsPalette.paper.opacity(0.6), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
