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
        VStack(alignment: .leading, spacing: 20) {
            livePreviewCard

            SettingsSection(title: "Notch & Surface") {
                SettingsGroupBox {
                    HStack(alignment: .top, spacing: 16) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Collapsed style")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(MagnetiteColor.textSecondary)
                            HStack(alignment: .top, spacing: 10) {
                                styleThumb(id: "auto", label: "Auto")
                                styleThumb(id: "notch", label: "Notch")
                                styleThumb(id: "pill", label: "Pill")
                            }
                        }
                        Spacer(minLength: 4)
                        Rectangle()
                            .fill(Color.white.opacity(0.08))
                            .frame(width: 0.75, height: 74)
                            .padding(.top, 16)
                        Spacer(minLength: 4)
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Surface")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(MagnetiteColor.textSecondary)
                            HStack(alignment: .top, spacing: 10) {
                                surfaceThumb(id: "oled", label: "OLED")
                                surfaceThumb(id: "glass", label: "Glass")
                                surfaceThumb(id: "frosted", label: "Smoked")
                            }
                        }
                    }
                    .padding(14)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(Color.white.opacity(0.06)).frame(height: 0.5).padding(.leading, 14)
                    }

                    SettingsMenuRow(
                        title: "Border outline",
                        selection: $rimStyle,
                        options: [("none", "None"), ("subtle", "Subtle"), ("crisp", "Crisp")]
                    )
                    SettingsMenuRow(
                        title: "Equalizer",
                        selection: $eqStyle,
                        options: [("mono", "Apple Green"), ("tinted", "Album Tint"), ("off", "Hidden")]
                    )
                    SettingsMenuRow(
                        title: "When paused",
                        selection: $idleMode,
                        options: [("show", "Always show"), ("dim", "Dim softly"), ("hide", "Auto-hide")],
                        isLast: true
                    )
                }
            }

            SettingsSection(title: "Plugin HUD & Signals") {
                SettingsGroupBox {
                    SettingsMenuRow(
                        title: "Shell preset",
                        selection: $hudGlowStyle,
                        options: [
                            ("halo", "Halo Lumina (Reactive Aura)"),
                            ("obsidian", "Obsidian Precision (NotchOwl)"),
                            ("glass", "Liquid Glass (macOS Sequoia)"),
                            ("stealth", "Stealth Mono")
                        ]
                    )
                    SettingsMenuRow(
                        title: "Aura color",
                        selection: $auraColorOverride,
                        options: [
                            ("auto", "Auto (from active plugin)"),
                            ("blue", "System Blue"),
                            ("purple", "Electric Purple"),
                            ("amber", "Warm Amber"),
                            ("green", "Apple Green")
                        ]
                    )
                    SettingsMenuRow(
                        title: "Expanded layout",
                        selection: $hudLayoutMode,
                        options: [
                            ("studio", "Pro Studio OLED Columns"),
                            ("adaptive", "Adaptive (Overview + Tabs)"),
                            ("single", "Single Plugin Tab"),
                            ("bento", "Swiss Precision Overview")
                        ]
                    )
                    SettingsMenuRow(
                        title: "Status signals",
                        selection: $statusSignalStyle,
                        options: [
                            ("calm", "Calm Hardware-Native"),
                            ("alive", "Halo Alive Pulse"),
                            ("mono", "Minimalist Mono")
                        ],
                        isLast: true
                    )
                }
            }

            SettingsSection(title: "Dimensions") {
                SettingsGroupBox {
                    SettingsSliderRow(title: "Collapsed width", value: $collapsedWidth, range: 150...270, step: 2, unit: "pt")
                    SettingsSliderRow(title: "Collapsed height", value: $collapsedHeight, range: 24...38, step: 1, unit: "pt")
                    SettingsSliderRow(title: "Corner roundness", value: $cornerRadius, range: 8...22, step: 1, unit: "pt")
                    if previewIsPill {
                        SettingsSliderRow(title: "Top offset", value: $pillTopOffset, range: 2...14, step: 1, unit: "pt")
                    }
                    SettingsRow(title: "Expanded HUD", isLast: true) {
                        SettingsIconSegmentedControl(
                            selection: Binding(
                                get: { Int(expandedWidth) },
                                set: {
                                    expandedWidth = Double($0)
                                    notifyLayoutChanged()
                                }
                            ),
                            options: [
                                (370, "Compact", "rectangle.compress.vertical"),
                                (410, "Standard", "rectangle"),
                                (450, "Wide", "rectangle.expand.vertical")
                            ]
                        )
                    }
                }
            }
        }
        .onChange(of: notchStyle) { _, _ in notifyLayoutChanged() }
        .onChange(of: hudLayoutMode) { _, _ in notifyLayoutChanged() }
    }

    private func notifyLayoutChanged() {
        NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil)
    }

    private var livePreviewCard: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                colors: [Color(red: 19 / 255, green: 21 / 255, blue: 31 / 255), Color(red: 13 / 255, green: 14 / 255, blue: 20 / 255)],
                startPoint: .top,
                endPoint: .bottom
            )
            Rectangle().fill(Color.black.opacity(0.38)).frame(height: 22)

            ZStack(alignment: .top) {
                if previewExpanded {
                    expandedPreviewSample
                        .transition(previewTransition)
                } else {
                    collapsedPreviewSample
                        .transition(previewTransition)
                }
            }
            .animation(MagnetiteMotion.subviewSlide, value: previewExpanded)

            VStack {
                Spacer()
                HStack {
                    Text(previewExpanded
                         ? "\(Int(expandedWidth))pt · \(surfaceMaterial)"
                         : "\(Int(collapsedWidth))×\(Int(collapsedHeight))pt · r\(Int(cornerRadius))")
                        .font(MagnetiteFont.timestamp)
                        .foregroundStyle(MagnetiteColor.textMuted)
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
        .frame(height: 140)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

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
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(rim, lineWidth: rimStyle == "none" ? 0 : 1)
            } else if rimStyle != "none" {
                NotchEarShape(topEarRadius: 7, bottomRadius: radius, closeTop: false, inset: 0.5)
                    .stroke(rim, lineWidth: 1)
            }
        }
        .padding(.top, previewIsPill ? pillTopOffset : 0)
        .opacity(idleMode == "dim" ? 0.62 : 1.0)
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
                    .frame(width: 34, height: 34)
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
        .padding(.horizontal, 22)
        .padding(.vertical, 12)
        .frame(width: expandedWidth * 0.72 + 18)
        .background(NotchEarShape(topEarRadius: 9, bottomRadius: 18).fill(fill))
        .shadow(
            color: hudGlowStyle == "halo" ? Color.accentColor.opacity(0.32) : .clear,
            radius: hudGlowStyle == "halo" ? 12 : 0,
            y: 4
        )
        .overlay {
            if rimStyle != "none" {
                NotchEarShape(topEarRadius: 9, bottomRadius: 18, closeTop: false, inset: 0.5)
                    .stroke(rim, lineWidth: 1)
            }
        }
        .animation(MagnetiteMotion.primitive, value: expandedWidth)
        .animation(MagnetiteMotion.primitive, value: hudGlowStyle)
    }

    private func styleThumb(id: String, label: String) -> some View {
        let isSelected = notchStyle == id
        return Button {
            withAnimation(MagnetiteMotion.primitive) { notchStyle = id }
        } label: {
            VStack(spacing: 6) {
                ZStack(alignment: .top) {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(LinearGradient(
                            colors: [Color(red: 28 / 255, green: 52 / 255, blue: 92 / 255), Color(red: 14 / 255, green: 26 / 255, blue: 52 / 255)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                    if id == "notch" {
                        bottomNotchShape(5)
                            .fill(Color.black)
                            .overlay(bottomNotchShape(5).strokeBorder(Color.white.opacity(0.28), lineWidth: 0.75))
                            .frame(width: 38, height: 12)
                    } else if id == "pill" {
                        Capsule(style: .continuous)
                            .fill(Color(red: 12 / 255, green: 12 / 255, blue: 16 / 255))
                            .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(0.28), lineWidth: 0.75))
                            .frame(width: 44, height: 12)
                            .padding(.top, 8)
                    } else {
                        Image(systemName: "macbook")
                            .font(.system(size: 16, weight: .light))
                            .foregroundStyle(.white.opacity(0.9))
                            .padding(.top, 14)
                    }
                }
                .frame(width: 60, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(isSelected ? Color(red: 59 / 255, green: 130 / 255, blue: 246 / 255) : Color.white.opacity(0.10), lineWidth: isSelected ? 2 : 1)
                )

                Text(label)
                    .font(.system(size: 11.5, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
                    .lineLimit(1)
                    .fixedSize()
            }
            .frame(width: 60)
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.96))
        .focusEffectDisabled()
    }

    private func surfaceThumb(id: String, label: String) -> some View {
        let isSelected = surfaceMaterial == id
        let circleFill: Color = switch id {
        case "glass": Color(red: 18 / 255, green: 20 / 255, blue: 28 / 255).opacity(0.88)
        case "frosted": Color(red: 46 / 255, green: 50 / 255, blue: 64 / 255).opacity(0.76)
        default: Color.black
        }

        return Button {
            withAnimation(MagnetiteMotion.primitive) { surfaceMaterial = id }
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(LinearGradient(
                            colors: [Color(red: 28 / 255, green: 52 / 255, blue: 92 / 255), Color(red: 14 / 255, green: 26 / 255, blue: 52 / 255)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                    Circle()
                        .fill(circleFill)
                        .overlay(Circle().strokeBorder(Color.white.opacity(id == "oled" ? 0.14 : 0.28), lineWidth: 1))
                        .frame(width: 30, height: 30)
                }
                .frame(width: 60, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(isSelected ? Color(red: 59 / 255, green: 130 / 255, blue: 246 / 255) : Color.white.opacity(0.10), lineWidth: isSelected ? 2 : 1)
                )

                Text(label)
                    .font(.system(size: 11.5, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
                    .lineLimit(1)
                    .fixedSize()
            }
            .frame(width: 60)
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.96))
        .focusEffectDisabled()
    }
}
