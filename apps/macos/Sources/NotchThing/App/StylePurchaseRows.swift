#if APPSTORE
import SwiftUI

/// Buying in the App Store edition: the style being previewed, all of them, or getting back what was bought before.
struct StyleLicenseRows: View {
    let styles: StyleStore

    private var shop: StylesPurchases { styles.license }
    /// A ready-made style on the stage. People's own styles come with All styles.
    private var shown: StyleSpec? {
        styles.readyMade.first { $0.id == (styles.preview?.id ?? styles.active.id) }
    }

    var body: some View {
        Group {
            if shop.isForSale { rows } else if let preview = styles.preview {
                SettingsRow(title: "You’re previewing \(preview.name)", subtitle: "This build can show styles but not use them.", isLast: true) { EmptyView() }
            }
        }
        .task { await shop.loadPrices(for: styles.readyMade.map(\.id)) }
    }

    @ViewBuilder private var rows: some View {
        if shop.isUnlocked {
            SettingsRow(title: "All styles", subtitle: "Yours, on the Macs using your Apple Account.", isLast: true) { EmptyView() }
        } else {
            if let shown {
                if shop.owns(shown.id, isCustom: false) {
                    SettingsRow(title: shown.name, subtitle: styles.active.id == shown.id ? "Yours, and in use." : "Yours.") { EmptyView() }
                } else {
                    SettingsRow(title: shown.name, subtitle: "Buy once, keep it.") {
                        price(StylesProduct.id(for: shown.id), label: shown.name) { SettingsSecondaryPill(title: $0, action: $1) }
                    }
                }
            }
            SettingsRow(title: "All styles", subtitle: "All \(styles.readyMade.count), new ones, and your own.") {
                price(StylesProduct.all, label: "All styles") { SettingsPrimaryPill(title: $0, action: $1) }
            }
            SettingsRow(title: message.title, subtitle: message.detail, isLast: true) {
                if shop.problem == .unreachable {
                    SettingsSecondaryPill(title: "Try again") { Task { await shop.loadPrices(for: styles.readyMade.map(\.id)) } }
                } else {
                    SettingsSecondaryPill(title: "Restore") { Task { await shop.restore() } }
                        .disabled(shop.isWorking)
                }
            }
        }
    }

    @ViewBuilder
    private func price(_ product: String, label: String, @ViewBuilder button: (String, @escaping () -> Void) -> some View) -> some View {
        if let price = shop.prices[product] {
            button(price) { Task { await styles.buy(product) } }
                .disabled(shop.isWorking)
                .opacity(shop.isWorking ? 0.5 : 1)
                .accessibilityLabel("Buy \(label), \(price)")
        } else if shop.problem != .unreachable {
            ProgressView().controlSize(.small)
        }
    }

    private var message: (title: String, detail: String) {
        switch shop.problem {
        case nil: ("Already bought?", "Brings back what you bought on another Mac.")
        case .unreachable: ("Can’t reach the App Store", "Check your connection. Styles you own keep working.")
        case .pending: ("Waiting for approval", "Your style unlocks by itself once the purchase is approved.")
        case .notVerified: ("Couldn’t confirm the purchase", "The App Store’s answer didn’t check out. Try Restore in a few minutes.")
        case .nothingToRestore: ("Nothing to restore", "No styles were bought with this Apple Account.")
        }
    }
}
#endif
