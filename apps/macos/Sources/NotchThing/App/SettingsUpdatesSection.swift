import SwiftUI

struct SettingsUpdatesSection: View {
    let updateManager: UpdateManager

    var body: some View {
        SettingsSection(
            title: "Software Updates",
            footnote: "Powered by Sparkle 2 with EdDSA signature verification. Never interrupts your notch."
        ) {
            SettingsGroupBox {
                SettingsRow(
                    title: "Current version",
                    subtitle: updateManager.currentVersionLabel
                ) {
                    PrimaryPillButton(title: "Check for Updates…") {
                        updateManager.checkForUpdates()
                    }
                    .disabled(!updateManager.isBundledApp)
                    .focusEffectDisabled()
                }
                SettingsRow(
                    title: "Check automatically every 24 hours",
                    subtitle: "Quietly checks in the background on launch",
                    isLast: true
                ) {
                    Toggle("", isOn: Bindable(updateManager).automaticallyChecksForUpdates)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .focusEffectDisabled()
                }
            }
        }
    }
}
