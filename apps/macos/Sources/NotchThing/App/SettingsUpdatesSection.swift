import SwiftUI

struct SettingsUpdatesSection: View {
    let updateManager: UpdateManager

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            SettingsSection(
                title: "Software Update",
                trailingText: updateManager.lastCheckedLabel,
                footnote: "Signed with Apple Developer ID, notarized, and verified with EdDSA "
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

            SettingsSection(title: "Automatic Updates") {
                SettingsGroupBox {
                    SettingsRow(
                        title: "Check for updates automatically",
                        subtitle: "Checks quietly every 24 hours in the background"
                    ) {
                        Toggle("", isOn: Bindable(updateManager).automaticallyChecksForUpdates)
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .focusEffectDisabled()
                    }
                    SettingsRow(
                        title: "Download updates automatically",
                        subtitle: "Downloads verified updates in the background for faster relaunch",
                        isLast: true
                    ) {
                        Toggle("", isOn: Bindable(updateManager).automaticallyDownloadsUpdates)
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .focusEffectDisabled()
                    }
                }
            }
        }
        .animation(MagnetiteMotion.morph, value: updateManager.status)
    }

    private var heroRow: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color(red: 32 / 255, green: 34 / 255, blue: 45 / 255), Color(red: 13 / 255, green: 13 / 255, blue: 18 / 255)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
                .overlay(
                    Image(systemName: "waveform")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                )
                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
                .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(headlineText)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(MagnetiteColor.textPrimary)
                Text(subtitleText)
                    .font(.system(size: 11.5))
                    .foregroundStyle(MagnetiteColor.textSecondary)
            }

            Spacer(minLength: 8)

            trailingControl
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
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
        case .idle: return "Click Check for Updates to look for newer signed releases."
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
                    .foregroundStyle(MagnetiteColor.textSecondary)
            }
        case .available:
            Text("New")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(Color(red: 124 / 255, green: 192 / 255, blue: 1.0))
                .padding(.horizontal, 9)
                .padding(.vertical, 3.5)
                .background(SettingsPalette.activeBlue.opacity(0.2), in: Capsule())
                .overlay(Capsule().strokeBorder(SettingsPalette.activeBlue.opacity(0.38), lineWidth: 0.75))
        default:
            PrimaryPillButton(title: "Check for Updates") {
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
                Text("Direct download required: build \(updateManager.currentBundleVersion) cannot auto-upgrade via Sparkle.")
                    .font(.system(size: 11))
                    .foregroundStyle(MagnetiteColor.textSecondary)
            }

            HStack {
                SoftPillButton(title: "Later") {
                    withAnimation(MagnetiteMotion.morph) { updateManager.status = .idle }
                }
                .focusEffectDisabled()
                Spacer()
                Button {
                    updateManager.installAvailableUpdate()
                } label: {
                    Text(canSparkleInstall ? "Download & Install" : "Open Release Page")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6.5)
                        .background(SettingsPalette.activeBlue, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.96))
                .focusEffectDisabled()
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(SettingsPalette.activeBlue.opacity(0.055))
        .overlay(alignment: .top) { Rectangle().fill(SettingsPalette.divider).frame(height: 0.75) }
    }

    private func availablePanelHeader(version: String, sizeLabel: String?) -> some View {
        HStack(spacing: 8) {
            Text("Version \(version)")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
            Text(sizeLabel.map { "EdDSA Verified · \($0)" } ?? "EdDSA Verified")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(Color(red: 124 / 255, green: 192 / 255, blue: 1.0))
                .padding(.horizontal, 8)
                .padding(.vertical, 2.5)
                .background(SettingsPalette.activeBlue.opacity(0.18), in: Capsule())
                .overlay(Capsule().strokeBorder(SettingsPalette.activeBlue.opacity(0.34), lineWidth: 0.75))
            Spacer()
        }
    }

    private func releaseNotesCard(_ notes: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(notes.prefix(5), id: \.self) { note in
                HStack(alignment: .top, spacing: 8) {
                    Text("•")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color(red: 124 / 255, green: 192 / 255, blue: 1.0))
                    Text(note)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.white.opacity(0.8))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.black.opacity(0.34), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Color.white.opacity(0.06), lineWidth: 0.75))
    }
}
