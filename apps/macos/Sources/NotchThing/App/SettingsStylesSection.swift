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
