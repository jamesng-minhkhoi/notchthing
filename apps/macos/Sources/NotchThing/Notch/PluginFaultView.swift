import SwiftUI

/// One fault look for the Overview card and the expanded stage, so a broken plugin never reads as "Idle".
struct PluginFaultView: View {
    let detail: String
    let onReload: () -> Void
    var onDisable: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Plugin hit an error", systemImage: "exclamationmark.triangle.fill")
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(MagnetiteColor.textPrimary)
            Text(detail)
                .font(MagnetiteFont.rowSub)
                .foregroundStyle(MagnetiteColor.textSecondary)
                .lineLimit(2)
            HStack(spacing: 6) {
                SoftPillButton(title: "Reload", action: onReload)
                if let onDisable { SoftPillButton(title: "Disable", action: onDisable) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
