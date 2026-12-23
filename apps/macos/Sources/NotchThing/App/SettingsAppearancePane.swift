import SwiftUI

struct SettingsAppearancePane: View {
    var styles = StyleStore.shared
    @State private var editing: StyleSpec?
    @AppStorage(NotchSettingsKey.notchStyle) private var notchStyle = NotchSettingsDefaults.notchStyle
    @AppStorage(NotchSettingsKey.collapsedWidth) private var collapsedWidth = NotchSettingsDefaults.collapsedWidth
    @AppStorage(NotchSettingsKey.collapsedHeight) private var collapsedHeight = NotchSettingsDefaults.collapsedHeight
    @AppStorage(NotchSettingsKey.cornerRadius) private var cornerRadius = NotchSettingsDefaults.cornerRadius
    @AppStorage(NotchSettingsKey.pillTopOffset) private var pillTopOffset = NotchSettingsDefaults.pillTopOffset
    @AppStorage(NotchSettingsKey.expandedWidth) private var expandedWidth = NotchSettingsDefaults.expandedWidth
    @AppStorage(NotchSettingsKey.surfaceMaterial) private var surfaceMaterial = NotchSettingsDefaults.surfaceMaterial
    @AppStorage(NotchSettingsKey.rimStyle) private var rimStyle = NotchSettingsDefaults.rimStyle
    @AppStorage(NotchSettingsKey.idleMode) private var idleMode = NotchSettingsDefaults.idleMode
    @AppStorage(NotchSettingsKey.hudGlowStyle) private var hudGlowStyle = NotchSettingsDefaults.hudGlowStyle
    @AppStorage(NotchSettingsKey.hudLayoutMode) private var hudLayoutMode = NotchSettingsDefaults.hudLayoutMode
    @AppStorage(NotchSettingsKey.statusSignalStyle) private var statusSignalStyle = NotchSettingsDefaults.statusSignalStyle
    @AppStorage(NotchSettingsKey.auraColorOverride) private var auraColorOverride = NotchSettingsDefaults.auraColorOverride

    private var previewIsPill: Bool { notchStyle == "pill" }

    var body: some View {
        Group {
            if let editing {
                StyleEditorPane(styles: styles, original: editing) { closeEditor() }
                    .transition(MagnetiteMotion.silkContentTransition)
            } else {
                settings.transition(MagnetiteMotion.silkContentTransition)
            }
        }
        .onDisappear { styles.endPreview() }
        // Opening a shared file while editing shows that style instead.
        .onChange(of: styles.isEditing) { _, isEditing in if !isEditing, editing != nil { closeEditor() } }
        .onChange(of: notchStyle) { _, _ in notifyLayoutChanged() }
        .onChange(of: hudLayoutMode) { _, _ in notifyLayoutChanged() }
    }

    private func closeEditor() {
        withAnimation(MagnetiteMotion.subviewSlide) { editing = nil }
    }

    private var settings: some View {
        VStack(spacing: 0) {
            SettingsPaneHeading(title: "Appearance", description: SettingsCategory.appearance.summary)
                .padding(.bottom, 16)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    if styles.isOffered {
                        SettingsStylesSection(styles: styles) { spec in
                            withAnimation(MagnetiteMotion.subviewSlide) { editing = spec }
                        }
                    }
                    collapsedStyleSection
                    surfaceSection
                    sizeSection
                    hudLayoutSection
                    SettingsAppIconSection()
                    HStack {
                        Spacer()
                        SettingsSecondaryPill(title: "Reset to defaults") { NotchSettingsDefaults.resetAppearance() }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.bottom, 20)
            }
        }
    }

    private func notifyLayoutChanged() {
        NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil)
    }

    // MARK: - Sections

    private var collapsedStyleSection: some View {
        SettingsSection(title: "Collapsed style") {
            HStack(spacing: 8) {
                SettingsVisualCard(label: "Automatic", isSelected: notchStyle == "auto") {
                    withAnimation(MagnetiteMotion.primitive) { notchStyle = "auto" }
                } thumbnail: {
                    Image(systemName: "macbook")
                        .font(.system(size: 18, weight: .light))
                        .foregroundStyle(.white.opacity(0.88))
                }

                SettingsVisualCard(label: "Notch", isSelected: notchStyle == "notch") {
                    withAnimation(MagnetiteMotion.primitive) { notchStyle = "notch" }
                } thumbnail: {
                    VStack {
                        bottomNotchShape(6)
                            .fill(Color.black)
                            .overlay(bottomNotchShape(6).strokeBorder(Color.white.opacity(0.28), lineWidth: 0.75))
                            .frame(width: 46, height: 14)
                        Spacer()
                    }
                }

                SettingsVisualCard(label: "Floating pill", isSelected: notchStyle == "pill") {
                    withAnimation(MagnetiteMotion.primitive) { notchStyle = "pill" }
                } thumbnail: {
                    VStack {
                        Capsule(style: .continuous)
                            .fill(Color(red: 11 / 255, green: 11 / 255, blue: 16 / 255))
                            .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(0.28), lineWidth: 0.75))
                            .frame(width: 52, height: 14)
                            .padding(.top, 10)
                        Spacer()
                    }
                }
            }
        }
    }

    private var surfaceSection: some View {
        SettingsSection(title: "Surface") {
            HStack(spacing: 8) {
                surfaceCard(id: "oled", label: "OLED black", fill: Color.black, stroke: 0.18)
                surfaceCard(id: "glass", label: "Glass", fill: Color(red: 24 / 255, green: 28 / 255, blue: 42 / 255).opacity(0.76), stroke: 0.32)
                surfaceCard(id: "frosted", label: "Frosted", fill: Color(red: 58 / 255, green: 64 / 255, blue: 84 / 255).opacity(0.74), stroke: 0.26)
            }
            .padding(.bottom, 6)
            SettingsGroupBox {
                SettingsRow(title: "Border") {
                    SettingsSegmentedControl(
                        selection: $rimStyle,
                        options: [("none", "Off"), ("subtle", "Subtle"), ("crisp", "Crisp")]
                    )
                }

                SettingsRow(title: "Glow accent", subtitle: styles.active.isStandard ? "Soft light around the open HUD." : "Off while you use a style.") {
                    glowSwatches
                }

                SettingsRow(title: "When idle", isLast: true) {
                    SettingsSegmentedControl(
                        selection: $idleMode,
                        options: [("show", "Always show"), ("dim", "Dim"), ("hide", "Auto-hide")]
                    )
                }
            }
        }
    }

    private var sizeSection: some View {
        SettingsSection(
            title: "Size & Position",
            footnote: "Double-click any slider to reset it to its default value."
        ) {
            SettingsGroupBox {
                SettingsSliderRow(title: "Collapsed width", value: $collapsedWidth, range: 150...270, step: 2, unit: "pt", defaultValue: NotchSettingsDefaults.collapsedWidth)
                SettingsSliderRow(title: "Collapsed height", value: $collapsedHeight, range: 24...38, step: 1, unit: "pt", defaultValue: NotchSettingsDefaults.collapsedHeight)
                SettingsSliderRow(title: "Corner roundness", value: $cornerRadius, range: 8...22, step: 1, unit: "pt", defaultValue: NotchSettingsDefaults.cornerRadius)
                if previewIsPill {
                    SettingsSliderRow(title: "Top margin", value: $pillTopOffset, range: 2...14, step: 1, unit: "pt", defaultValue: NotchSettingsDefaults.pillTopOffset)
                }
                SettingsRow(title: "Expanded width", isLast: true) {
                    SettingsSegmentedControl(
                        selection: Binding(
                            get: { Int(expandedWidth) },
                            set: {
                                expandedWidth = Double($0)
                                notifyLayoutChanged()
                            }
                        ),
                        options: [(370, "Compact"), (410, "Standard"), (450, "Wide")]
                    )
                }
            }
        }
    }

    private var hudLayoutSection: some View {
        SettingsSection(title: "Expanded HUD") {
            SettingsGroupBox {
                SettingsMenuRow(
                    title: "Shell style",
                    selection: $hudGlowStyle,
                    options: [
                        ("halo", "Halo Lumina"),
                        ("obsidian", "Obsidian Precision"),
                        ("glass", "Liquid Glass"),
                        ("stealth", "Stealth Mono")
                    ]
                )
                SettingsMenuRow(
                    title: "Layout mode",
                    selection: $hudLayoutMode,
                    options: [
                        ("studio", "Studio Columns"),
                        ("adaptive", "Adaptive Overview"),
                        ("single", "Single Plugin"),
                        ("bento", "Precision Grid")
                    ]
                )
                SettingsMenuRow(
                    title: "Status signals",
                    selection: $statusSignalStyle,
                    options: [
                        ("calm", "Calm Native"),
                        ("alive", "Halo Pulse"),
                        ("mono", "Minimal Mono")
                    ],
                    isLast: true
                )
            }
        }
    }

    private func surfaceCard(id: String, label: String, fill: Color, stroke: Double) -> some View {
        SettingsVisualCard(label: label, isSelected: surfaceMaterial == id) {
            withAnimation(MagnetiteMotion.primitive) { surfaceMaterial = id }
        } thumbnail: {
            Circle()
                .fill(fill)
                .overlay(Circle().strokeBorder(Color.white.opacity(stroke), lineWidth: 1))
                .frame(width: 28, height: 28)
        }
    }

    private var glowSwatches: some View {
        let items: [(id: String, label: String, color: Color?)] = [
            ("auto", "Automatic (Active Plugin)", nil),
            ("blue", "Blue", MagnetiteColor.accentBlue),
            ("purple", "Purple", MagnetiteColor.accentPurple),
            ("amber", "Amber", MagnetiteColor.accentAmber),
            ("green", "Green", MagnetiteColor.equalizerGreen)
        ]
        return HStack(spacing: 8) {
            ForEach(items, id: \.id) { item in
                let isSelected = auraColorOverride == item.id && hudGlowStyle != "stealth"
                Button {
                    withAnimation(MagnetiteMotion.snap) {
                        auraColorOverride = item.id
                        if item.id != "auto", hudGlowStyle == "stealth" || hudGlowStyle == "obsidian" {
                            hudGlowStyle = "halo"
                        } else if hudGlowStyle == "stealth" {
                            hudGlowStyle = "halo"
                        }
                    }
                } label: {
                    Group {
                        if let color = item.color {
                            Circle().fill(color)
                        } else {
                            Circle().fill(AngularGradient(
                                colors: [MagnetiteColor.equalizerGreen, MagnetiteColor.accentBlue, .purple, .orange, MagnetiteColor.equalizerGreen],
                                center: .center
                            ))
                        }
                    }
                    .frame(width: 19, height: 19)
                    .overlay(Circle().strokeBorder(Color.white.opacity(isSelected ? 0.95 : 0.2), lineWidth: isSelected ? 2 : 1))
                    .scaleEffect(isSelected ? 1.12 : 1.0)
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .help(item.label)
            }
        }
    }

}
