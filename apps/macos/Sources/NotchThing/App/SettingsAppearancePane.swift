import SwiftUI

struct SettingsAppearancePane: View {
    @AppStorage(NotchSettingsKey.notchStyle) private var notchStyle = NotchSettingsDefaults.notchStyle
    @AppStorage(NotchSettingsKey.collapsedWidth) private var collapsedWidth = NotchSettingsDefaults.collapsedWidth
    @AppStorage(NotchSettingsKey.collapsedHeight) private var collapsedHeight = NotchSettingsDefaults.collapsedHeight
    @AppStorage(NotchSettingsKey.cornerRadius) private var cornerRadius = NotchSettingsDefaults.cornerRadius
    @AppStorage(NotchSettingsKey.pillTopOffset) private var pillTopOffset = NotchSettingsDefaults.pillTopOffset
    @AppStorage(NotchSettingsKey.expandedWidth) private var expandedWidth = NotchSettingsDefaults.expandedWidth
    @AppStorage(NotchSettingsKey.surfaceMaterial) private var surfaceMaterial = NotchSettingsDefaults.surfaceMaterial
    @AppStorage(NotchSettingsKey.rimStyle) private var rimStyle = NotchSettingsDefaults.rimStyle
    @AppStorage(NotchSettingsKey.eqStyle) private var eqStyle = NotchSettingsDefaults.eqStyle
    @AppStorage(NotchSettingsKey.idleMode) private var idleMode = NotchSettingsDefaults.idleMode
    @AppStorage(NotchSettingsKey.hudGlowStyle) private var hudGlowStyle = NotchSettingsDefaults.hudGlowStyle
    @AppStorage(NotchSettingsKey.hudLayoutMode) private var hudLayoutMode = NotchSettingsDefaults.hudLayoutMode
    @AppStorage(NotchSettingsKey.statusSignalStyle) private var statusSignalStyle = NotchSettingsDefaults.statusSignalStyle
    @AppStorage(NotchSettingsKey.auraColorOverride) private var auraColorOverride = NotchSettingsDefaults.auraColorOverride

    @State private var previewExpanded = false

    private var previewIsPill: Bool { notchStyle == "pill" }

    private var previewTransition: AnyTransition {
        guard !MagnetiteMotion.reduceMotion else { return .opacity }
        return .modifier(
            active: BlurDissolveModifier(opacity: 0, blur: 4, scale: 0.96),
            identity: BlurDissolveModifier(opacity: 1, blur: 0, scale: 1.0)
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            pinnedStage

            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 20) {
                    collapsedStyleSection
                    surfaceSection
                    sizeSection
                    hudLayoutSection
                }
                .padding(.horizontal, 24)
                .padding(.top, 18)
                .padding(.bottom, 28)
            }
        }
        .onChange(of: notchStyle) { _, _ in notifyLayoutChanged() }
        .onChange(of: hudLayoutMode) { _, _ in notifyLayoutChanged() }
    }

    private func notifyLayoutChanged() {
        NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil)
    }

    // MARK: - Pinned Live Stage

    private var pinnedStage: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                LinearGradient(
                    colors: [Color(red: 22 / 255, green: 27 / 255, blue: 42 / 255), Color(red: 14 / 255, green: 17 / 255, blue: 27 / 255)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                HStack {
                    Text("  Finder  File  Edit")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.45))
                    Spacer()
                    Text("94%  Now")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.45))
                }
                .padding(.horizontal, 12)
                .frame(height: 22)
                .background(Color.black.opacity(0.36))

                ZStack(alignment: .top) {
                    if previewExpanded {
                        expandedPreviewSample.transition(previewTransition)
                    } else {
                        collapsedPreviewSample.transition(previewTransition)
                    }
                }
                .animation(MagnetiteMotion.subviewSlide, value: previewExpanded)

                VStack {
                    Spacer()
                    HStack {
                        Text(previewExpanded
                             ? "\(Int(expandedWidth)) pt · \(surfaceLabel)"
                             : "\(Int(collapsedWidth)) × \(Int(collapsedHeight)) pt · r\(Int(cornerRadius))")
                            .font(MagnetiteFont.timestamp)
                            .foregroundStyle(Color.white.opacity(0.6))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(Color.black.opacity(0.42), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75))
                            .contentTransition(.numericText())
                            .animation(MagnetiteMotion.snap, value: collapsedWidth)
                            .animation(MagnetiteMotion.snap, value: collapsedHeight)
                            .animation(MagnetiteMotion.snap, value: cornerRadius)
                            .animation(MagnetiteMotion.snap, value: expandedWidth)
                        Spacer()
                        SettingsPillToggle(selection: $previewExpanded, leftLabel: "Collapsed", rightLabel: "Expanded")
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 9)
                }
            }
            .frame(height: 132)
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(Color.white.opacity(0.09), lineWidth: 1))
            .padding(.horizontal, 24)
            .padding(.top, 14)
            .padding(.bottom, 12)

            Rectangle().fill(SettingsPalette.divider).frame(height: 0.75)
        }
        .background(Color(red: 15 / 255, green: 16 / 255, blue: 22 / 255).opacity(0.85))
    }

    private var surfaceLabel: String {
        switch surfaceMaterial {
        case "glass": return "Glass"
        case "frosted": return "Frosted"
        default: return "OLED"
        }
    }

    private var glowPreviewColor: Color {
        if hudGlowStyle == "stealth" { return .clear }
        switch auraColorOverride {
        case "blue": return Color(red: 10 / 255, green: 132 / 255, blue: 1.0)
        case "purple": return Color(red: 191 / 255, green: 90 / 255, blue: 242 / 255)
        case "amber": return Color(red: 1.0, green: 159 / 255, blue: 10 / 255)
        case "green": return MagnetiteColor.equalizerGreen
        default: return Color(red: 99 / 255, green: 102 / 255, blue: 241 / 255)
        }
    }

    // MARK: - Sections

    private var collapsedStyleSection: some View {
        SettingsSection(title: "Collapsed Style") {
            SettingsGroupBox {
                HStack(spacing: 10) {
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

                    SettingsVisualCard(label: "Floating Pill", isSelected: notchStyle == "pill") {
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
                .padding(12)
            }
        }
    }

    private var surfaceSection: some View {
        SettingsSection(title: "Surface & Finish") {
            SettingsGroupBox {
                HStack(spacing: 10) {
                    surfaceCard(id: "oled", label: "OLED Black", fill: Color.black, stroke: 0.18)
                    surfaceCard(id: "glass", label: "Glass", fill: Color(red: 24 / 255, green: 28 / 255, blue: 42 / 255).opacity(0.76), stroke: 0.32)
                    surfaceCard(id: "frosted", label: "Frosted", fill: Color(red: 58 / 255, green: 64 / 255, blue: 84 / 255).opacity(0.74), stroke: 0.26)
                }
                .padding(12)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(SettingsPalette.divider).frame(height: 0.75).padding(.leading, 14)
                }

                SettingsRow(title: "Border") {
                    SettingsSegmentedControl(
                        selection: $rimStyle,
                        options: [("none", "Off"), ("subtle", "Subtle"), ("crisp", "Crisp")]
                    )
                }

                SettingsRow(title: "Glow accent", subtitle: "Subtle ambient glow around the expanded HUD") {
                    glowSwatches
                }

                SettingsRow(title: "Equalizer") {
                    SettingsSegmentedControl(
                        selection: $eqStyle,
                        options: [("mono", "Green"), ("tinted", "Album tint"), ("off", "Off")]
                    )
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
            ("blue", "Blue", Color(red: 10 / 255, green: 132 / 255, blue: 1.0)),
            ("purple", "Purple", Color(red: 191 / 255, green: 90 / 255, blue: 242 / 255)),
            ("amber", "Amber", Color(red: 1.0, green: 159 / 255, blue: 10 / 255)),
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
                                colors: [MagnetiteColor.equalizerGreen, SettingsPalette.activeBlue, .purple, .orange, MagnetiteColor.equalizerGreen],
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

    // MARK: - Live Preview Samples

    private var collapsedPreviewSample: some View {
        let rim = NotchSettingsDefaults.rimColor(for: rimStyle)
        let fill = NotchSettingsDefaults.collapsedFill(for: surfaceMaterial, isPill: previewIsPill)
        let eqTint = eqStyle == "tinted" ? Color(red: 103 / 255, green: 183 / 255, blue: 209 / 255) : MagnetiteColor.equalizerGreen
        let radius = previewIsPill ? min(cornerRadius * 1.4, collapsedHeight / 2) : cornerRadius

        return HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 60 / 255, green: 122 / 255, blue: 150 / 255), Color(red: 20 / 255, green: 34 / 255, blue: 44 / 255)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 17, height: 17)
            Text("a little reason to be happy")
                .font(.system(size: 10.5))
                .foregroundStyle(MagnetiteColor.textPrimary)
                .lineLimit(1)
            if eqStyle != "off" { FourBarEqualizer(isPlaying: true, tint: eqTint) }
        }
        .padding(.horizontal, previewIsPill ? 10 : 17)
        .frame(width: previewIsPill ? collapsedWidth : collapsedWidth + 14, height: collapsedHeight)
        .background(
            Group {
                if previewIsPill {
                    RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill)
                } else {
                    NotchEarShape(topEarRadius: 7, bottomRadius: radius).fill(fill)
                }
            }
        )
        .overlay {
            if previewIsPill {
                RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(rim, lineWidth: rimStyle == "none" ? 0 : 1)
            } else if rimStyle != "none" {
                NotchEarShape(topEarRadius: 7, bottomRadius: radius, closeTop: false, inset: 0.5).stroke(rim, lineWidth: 1)
            }
        }
        .padding(.top, previewIsPill ? pillTopOffset : 0)
        .opacity(idleMode == "dim" ? 0.62 : (idleMode == "hide" ? 0.25 : 1.0))
        .animation(MagnetiteMotion.primitive, value: notchStyle)
        .animation(MagnetiteMotion.primitive, value: collapsedWidth)
        .animation(MagnetiteMotion.primitive, value: collapsedHeight)
        .animation(MagnetiteMotion.primitive, value: cornerRadius)
        .animation(MagnetiteMotion.primitive, value: pillTopOffset)
    }

    private var expandedPreviewSample: some View {
        let rim = NotchSettingsDefaults.rimColor(for: rimStyle)
        let fill = NotchSettingsDefaults.collapsedFill(for: surfaceMaterial, isPill: false)
        let eqTint = eqStyle == "tinted" ? Color(red: 103 / 255, green: 183 / 255, blue: 209 / 255) : MagnetiteColor.equalizerGreen

        return VStack(spacing: 8) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(LinearGradient(colors: [Color(red: 60 / 255, green: 122 / 255, blue: 150 / 255), Color(red: 20 / 255, green: 34 / 255, blue: 44 / 255)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 32, height: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text("a little reason to be happy")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(MagnetiteColor.textPrimary)
                        .lineLimit(1)
                    Text("Sailence · YouTube")
                        .font(.system(size: 10))
                        .foregroundStyle(MagnetiteColor.textSecondary)
                }
                Spacer()
                if eqStyle != "off" { FourBarEqualizer(isPlaying: true, tint: eqTint) }
            }
            Capsule(style: .continuous)
                .fill(Color.white.opacity(0.14))
                .frame(height: 3.5)
                .overlay(alignment: .leading) {
                    Capsule(style: .continuous).fill(MagnetiteColor.textPrimary).frame(width: 78, height: 3.5)
                }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 11)
        .frame(width: expandedWidth * 0.72 + 16)
        .background(NotchEarShape(topEarRadius: 9, bottomRadius: 18).fill(fill))
        .shadow(color: glowPreviewColor.opacity(0.36), radius: 14, y: 4)
        .overlay {
            if rimStyle != "none" {
                NotchEarShape(topEarRadius: 9, bottomRadius: 18, closeTop: false, inset: 0.5).stroke(rim, lineWidth: 1)
            }
        }
        .animation(MagnetiteMotion.primitive, value: expandedWidth)
        .animation(MagnetiteMotion.primitive, value: auraColorOverride)
        .animation(MagnetiteMotion.primitive, value: hudGlowStyle)
    }
}
