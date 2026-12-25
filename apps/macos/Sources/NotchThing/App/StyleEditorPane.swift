import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Make or change your own style. Everything shows on the stage at once; nothing is kept until it's saved.
struct StyleEditorPane: View {
    let styles: StyleStore
    let original: StyleSpec
    let onClose: () -> Void

    @State private var draft: StyleSpec
    @State private var problem: String?

    init(styles: StyleStore, original: StyleSpec, onClose: @escaping () -> Void) {
        self.styles = styles
        self.original = original
        self.onClose = onClose
        _draft = State(initialValue: original)
    }

    private static let cards = ["#1F4D3A", "#5A1E2E", "#24305E", "#E9DFCB", "#2B2C2E"].compactMap { StyleColor(hex: $0) }
    private static let accents = ["#F2CE5C", "#FFFFFF", "#FF9A5C", "#9BE8C0", "#17181A"].compactMap { StyleColor(hex: $0) }

    private var isPhoto: Bool { draft.finish == .photo }
    private var hasPhoto: Bool { draft.photoData != nil || draft.photo != nil }

    var body: some View {
        VStack(spacing: 0) {
            Button { close() } label: {
                Label("Appearance", systemImage: "chevron.left")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(SettingsPalette.muted)
                    .contentShape(Rectangle())
            }
            .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.97))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            SettingsPaneHeading(title: "My style", description: "Change anything, watch it live.").padding(.bottom, 16)
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 10) {
                    fields
                    Text(problem ?? footnote)
                        .font(.system(size: 11))
                        .foregroundStyle(problem == nil ? SettingsPalette.muted : SettingsPalette.error)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 16)
                    HStack(spacing: 8) {
                        Spacer()
                        SettingsSecondaryPill(title: "Share as file") { StyleFilePanels.share(draft, from: styles) }
                        SettingsPrimaryPill(title: saveTitle, action: save)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                }
                .padding(.bottom, 20)
            }
        }
        .onAppear { styles.show(draft: draft) }
        .onDisappear { if styles.isEditing { styles.endPreview() } }
        .onChange(of: draft) { _, new in styles.show(draft: new) }
        .onExitCommand(perform: close)
    }

    private var fields: some View {
        SettingsGroupBox {
            SettingsRow(title: "Name") {
                TextField("My style", text: $draft.name)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .foregroundStyle(SettingsPalette.ink)
                    .padding(.horizontal, 10)
                    .frame(width: 168, height: 26)
                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(SettingsPalette.tile))
                    .onChange(of: draft.name) { _, new in
                        if new.count > StyleFile.maxNameLength { draft.name = String(new.prefix(StyleFile.maxNameLength)) }
                    }
            }
            SettingsRow(title: "Cards") {
                SettingsSegmentedControl(selection: finish, options: [(.plain, "Plain"), (.brushed, "Brushed"), (.photo, "Photo")])
            }
            if isPhoto {
                SettingsRow(title: "Photo") {
                    SettingsSecondaryPill(title: "Change photo…") { choosePhoto() }
                }
            } else {
                SettingsRow(title: "Card color") {
                    StyleSwatches(label: "Card color", colors: Self.cards, selection: $draft.card)
                }
            }
            SettingsRow(title: "Accent") {
                StyleSwatches(label: "Accent", colors: Self.accents, selection: Binding(get: { draft.accent ?? .white }, set: { draft.accent = $0 }))
            }
            SettingsRow(title: "Gauges") {
                SettingsSegmentedControl(selection: $draft.gauges, options: [(.smooth, "Smooth"), (.segments, "Segments")])
            }
            SettingsRow(title: "Readability", isLast: true) {
                Text(readability.text)
                    .font(.system(size: 12))
                    .foregroundStyle(readability.isFine ? SettingsPalette.muted : SettingsPalette.error)
            }
        }
    }

    private var finish: Binding<StyleSpec.Finish> {
        Binding(get: { draft.finish }, set: { new in
            if new == .photo, !hasPhoto { choosePhoto() } else { draft.finish = new }
        })
    }

    private var footnote: String {
        if isPhoto, let veil = styles.preview?.base?.veil {
            return "Photos are darkened just enough to keep text readable. This one: \(Int((veil * 100).rounded()))%."
        }
        return "Text turns dark or light by itself to suit the card. The area around the camera stays black."
    }

    private var readability: (text: String, isFine: Bool) {
        guard let base = styles.preview?.base else { return ("", true) }
        let accent = base.accent.contrast(with: base.worst), text = base.ink.contrast(with: base.worst)
        return accent < 3
            ? ("Accent is hard to see, \(String(format: "%.1f", accent)):1", false)
            : ("Easy to read, \(String(format: "%.1f", text)):1", true)
    }

    private var saveTitle: String {
        if styles.license.isUnlocked { return "Use this style" }
        guard styles.license.isForSale else { return "Save" }
        #if APPSTORE
        return styles.license.prices[StylesProduct.all].map { "Unlock all for \($0)" } ?? "Save"
        #else
        return "Unlock for $9"
        #endif
    }

    private func choosePhoto() {
        guard let data = StyleFilePanels.choosePhoto() else { return }
        guard StylePhoto.decode(data, maxPixels: 64) != nil else {
            problem = StyleFileError.badPhoto.errorDescription
            return
        }
        problem = nil
        draft.photoData = data
        draft.veil = nil
        draft.finish = .photo
    }

    private func close() {
        styles.endPreview()
        onClose()
    }

    /// Always saves first, so paying (or not) never costs anyone their work.
    private func save() {
        do {
            draft.name = StyleFile.cleanName(draft.name)
            let saved = try styles.save(draft)
            styles.endPreview()
            styles.choose(saved.id)
            if !styles.license.isUnlocked, styles.license.isForSale {
                #if APPSTORE
                if styles.license.prices[StylesProduct.all] != nil { Task { await styles.buy(StylesProduct.all) } }
                #else
                styles.license.openCheckout()
                #endif
            }
            onClose()
        } catch {
            problem = (error as? StyleFileError)?.errorDescription ?? "Couldn’t save this style. Check that your disk isn’t full."
        }
    }
}

/// Five suggestions and a color well.
private struct StyleSwatches: View {
    let label: String
    let colors: [StyleColor]
    @Binding var selection: StyleColor

    var body: some View {
        HStack(spacing: 8) {
            ForEach(colors, id: \.hex) { color in
                let isSelected = selection == color
                Button { selection = color } label: {
                    Circle().fill(color.color)
                        .overlay(Circle().strokeBorder(SettingsPalette.rim, lineWidth: 1))
                        .frame(width: 18, height: 18)
                        .padding(3)
                        .overlay { if isSelected { Circle().strokeBorder(SettingsPalette.ink, lineWidth: 1.5) } }
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(label) \(color.hex)")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
            ColorPicker(label, selection: Binding(get: { selection.color }, set: { if let new = StyleColor(picked: $0) { selection = new } }), supportsOpacity: false)
                .labelsHidden()
        }
    }
}

extension StyleSpec {
    static var blank: StyleSpec {
        var spec = StyleSpec(id: StyleFile.newID(), name: "My style", card: StyleColor(hex: "#1F4D3A") ?? .nearBlack)
        spec.finish = .brushed
        spec.accent = StyleColor(hex: "#F2CE5C")
        return spec
    }
}

enum StyleFilePanels {
    static func open(into styles: StyleStore) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [StyleFile.contentType]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        styles.importFile(url)
    }

    static func share(_ spec: StyleSpec, from styles: StyleStore) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [StyleFile.contentType]
        panel.nameFieldStringValue = StyleFile.cleanName(spec.name).replacingOccurrences(of: "/", with: "-")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try StyleFile.export(spec, photoDirectory: styles.customDirectory).write(to: url, options: .atomic)
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    static func choosePhoto() -> Data? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        guard panel.runModal() == .OK, let url = panel.url,
              case let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0 else { return nil }
        // Empty data makes the editor say the photo can't be read.
        return size <= StylePhoto.maxFileBytes ? (try? Data(contentsOf: url)) ?? Data() : Data()
    }
}
