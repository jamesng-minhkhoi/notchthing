import SwiftUI

/// Appearance › Styles: every style can be tried on the stage; wearing one needs the license.
struct SettingsStylesSection: View {
    let styles: StyleStore
    let onEdit: (StyleSpec) -> Void
    @State private var deleting: StyleSpec?

    private var chosenID: String { styles.preview?.id ?? styles.active.id }
    private var chosenCustom: StyleSpec? { styles.custom.first { $0.id == chosenID } }

    var body: some View {
        SettingsSection(title: "Styles", footnote: styles.importProblem) {
            gallery.padding(.bottom, 6)
            SettingsGroupBox {
                if let mine = chosenCustom {
                    SettingsRow(title: mine.name, subtitle: "One of your own styles.") {
                        HStack(spacing: 6) {
                            SettingsSecondaryPill(title: "Delete") { deleting = mine }
                            SettingsSecondaryPill(title: "Edit") { onEdit(mine) }
                        }
                    }
                }
                SettingsRow(title: "Make your own", subtitle: "Your own colors, finish or photo.", isLast: !hasLicenseRows) {
                    HStack(spacing: 6) {
                        SettingsSecondaryPill(title: "Open file…") { StyleFilePanels.open(into: styles) }
                        SettingsSecondaryPill(title: "New style") { onEdit(.blank) }
                    }
                }
                StyleLicenseRows(styles: styles)
            }
        }
        .confirmationDialog("Delete “\(deleting?.name ?? "")”?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })) {
            Button("Delete", role: .destructive) {
                if let deleting { styles.delete(deleting.id) }
                deleting = nil
            }
        } message: {
            Text("This can’t be undone.")
        }
    }

    private var hasLicenseRows: Bool { styles.license.isForSale || styles.preview != nil }

    private var gallery: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 6) {
            card(.standard)
            ForEach(styles.all) { spec in
                card(styles.thumbnail(spec))
                    .contextMenu {
                        if styles.isCustom(spec.id) {
                            Button("Edit") { onEdit(spec) }
                            Button("Share as File…") { StyleFilePanels.share(spec, from: styles) }
                            Divider()
                            Button("Delete…", role: .destructive) { deleting = spec }
                        }
                    }
            }
        }
    }

    private func card(_ look: NotchStyle) -> some View {
        SettingsVisualCard(label: look.name, isSelected: chosenID == look.id, isCompact: true) {
            withAnimation(MagnetiteMotion.snap) { styles.choose(look.id) }
        } thumbnail: {
            StyleThumbnail(look: look)
        }
        .help(look.name)
    }
}

/// Buying, entering a key, and what happens when something goes wrong. Shown only in builds with a shop,
/// apart from the one line saying a style is only being looked at.
struct StyleLicenseRows: View {
    let styles: StyleStore
    @State private var sentToCheckout = false
    @State var enteringKey = false
    @State var key = ""
    @FocusState private var keyFocused: Bool

    private var license: StylesLicense { styles.license }

    var body: some View {
        if !license.isForSale {
            if let shown = styles.preview {
                SettingsRow(title: "You’re previewing \(shown.name)", subtitle: "This build can show styles but not use them.", isLast: true) { EmptyView() }
            }
        } else if license.isUnlocked {
            SettingsRow(title: "Styles unlocked", subtitle: unlockedText, isLast: true) {
                SettingsSecondaryPill(title: license.isWorking ? "Removing…" : "Remove from this Mac") {
                    Task { await license.removeFromThisMac() }
                }
                .disabled(license.isWorking)
            }
        } else if enteringKey {
            keyEntry
        } else {
            offer
            SettingsRow(title: "Already have a license key?", isLast: true) {
                SettingsSecondaryPill(title: "Enter key") { startEntering() }
            }
        }
    }

    private var unlockedText: String {
        license.failure == .notRemoved
            ? "You’re offline. Connect, then try again."
            : "Works offline, on up to 3 Macs."
    }

    @ViewBuilder private var offer: some View {
        if license.status == .inactive {
            SettingsRow(title: "Styles is no longer active", subtitle: "Your notch is back to Standard. Styles you made are still saved.") { buyButton }
        } else if sentToCheckout {
            SettingsRow(title: "Finish in your browser", subtitle: "Then enter the key from your receipt.") {
                SettingsSecondaryPill(title: "Reopen checkout") { license.openCheckout() }
            }
        } else {
            SettingsRow(title: styles.preview.map { "You’re previewing \($0.name)" } ?? "Unlock Styles", subtitle: "$9 once, for 3 Macs. New styles included.") { buyButton }
        }
    }

    private var buyButton: some View {
        SettingsPrimaryPill(title: "Unlock for $9") {
            license.openCheckout()
            withAnimation(MagnetiteMotion.snap) { sentToCheckout = true }
        }
    }

    private var keyEntry: some View {
        let message = failureText
        return VStack(alignment: .leading, spacing: 10) {
            Text(message.title).font(.system(size: 13, weight: .medium)).foregroundStyle(SettingsPalette.ink)
            TextField("License key", text: $key)
                .textFieldStyle(.plain)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(SettingsPalette.ink)
                .focused($keyFocused)
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(SettingsPalette.tile))
                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(license.failure == .wrongKey ? SettingsPalette.error : SettingsPalette.rim, lineWidth: 1))
                .onSubmit(submit)
                .onChange(of: key) { _, _ in license.clearFailure() }
            Text(message.detail)
                .font(.system(size: 12))
                .foregroundStyle(SettingsPalette.muted)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                SettingsSecondaryPill(title: "Cancel") { withAnimation(MagnetiteMotion.snap) { enteringKey = false } }
                SettingsPrimaryPill(title: license.isWorking ? "Checking…" : (license.failure == nil ? "Unlock" : "Try again"), action: submit)
                    .disabled(license.isWorking || key.isEmpty)
                    .opacity(license.isWorking || key.isEmpty ? 0.5 : 1)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var failureText: (title: String, detail: String) {
        switch license.failure {
        case nil, .notRemoved: ("Enter your license key", "It’s in your Polar receipt email.")
        case .wrongKey: ("Enter your license key", "That key doesn’t match a purchase. Copy it again from your receipt email.")
        case .tooManyMacs: ("This key is on 3 Macs already", "On a Mac you no longer use, open Settings and choose Remove from this Mac. Then try again here.")
        case .inactive: ("This key is no longer active", "It was refunded or turned off. You can buy Styles again at any time.")
        case .offline: ("Can’t reach the internet", "Your key is fine. Connect once to unlock, and after that Styles works offline.")
        case .unavailable: ("Couldn’t check your key", "The license service isn’t answering properly. Try again in a few minutes.")
        case .notSaved: ("Couldn’t save your key", "macOS didn’t let NotchThing use your Keychain. Unlock it, then try again.")
        }
    }

    private func startEntering() {
        license.clearFailure()
        withAnimation(MagnetiteMotion.snap) { enteringKey = true }
        keyFocused = true
    }

    private func submit() {
        guard !key.isEmpty, !license.isWorking else { return }
        Task {
            guard await styles.unlock(key: key) else { return }
            key = ""
            enteringKey = false
            sentToCheckout = false
        }
    }
}
