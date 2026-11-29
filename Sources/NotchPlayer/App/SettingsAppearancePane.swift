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

    @State private var previewExpanded = false

    private var previewIsPill: Bool { notchStyle == "pill" }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            livePreviewCard

            SettingsSection(title: "Collapsed Form Factor") {
                HStack(spacing: 10) {
                    formFactorCard(id: "auto", label: "Auto")
                    formFactorCard(id: "notch", label: "Notch")
                    formFactorCard(id: "pill", label: "Floating Pill")
                }
            }

            SettingsSection(title: "Geometry & Dimensions") {
                SettingsGroupBox {
                    SettingsSliderRow(
                        title: "Collapsed Width",
                        subtitle: "Adjust wing width for track title visibility",
                        value: $collapsedWidth,
                        range: 150...270,
                        step: 2,
                        unit: "pt"
                    )
                    SettingsSliderRow(
                        title: "Collapsed Height",
                        subtitle: "Match your menu bar height or go compact",
                        value: $collapsedHeight,
                        range: 24...38,
                        step: 1,
                        unit: "pt"
                    )
                    SettingsSliderRow(
                        title: "Corner Roundness",
                        subtitle: "Bottom corners (Notch) or full radius (Pill)",
                        value: $cornerRadius,
                        range: 8...22,
                        step: 1,
                        unit: "pt"
                    )
                    if previewIsPill {
                        SettingsSliderRow(
                            title: "Top Floating Offset",
                            subtitle: "Vertical gap below the top of the screen",
                            value: $pillTopOffset,
                            range: 2...14,
                            step: 1,
                            unit: "pt"
                        )
                    }
                    SettingsRow(
                        title: "Expanded HUD Width",
                        subtitle: "Player stage width when open"
                    ) {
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

            SettingsSection(title: "Surface, Outline & Visualizer") {
                SettingsGroupBox {
                    SettingsRow(
                        title: "Surface Material",
                        subtitle: "OLED blends into hardware notch; Glass adds depth"
                    ) {
                        SettingsSegmentedControl(
                            selection: $surfaceMaterial,
                            options: [("oled", "OLED"), ("glass", "Magnetite"), ("frosted", "Smoked")]
                        )
                    }
                    SettingsRow(
                        title: "Border Rim Outline",
                        subtitle: "Subtle specular edge around notch/pill"
                    ) {
                        SettingsSegmentedControl(
                            selection: $rimStyle,
                            options: [("none", "None"), ("subtle", "Subtle"), ("crisp", "Crisp")]
                        )
                    }
                    SettingsRow(
                        title: "Equalizer Visualizer",
                        subtitle: "Live 4-bar waveform in collapsed & expanded HUD"
                    ) {
                        SettingsSegmentedControl(
                            selection: $eqStyle,
                            options: [("mono", "Silver Mist"), ("tinted", "Album Tint"), ("off", "Hidden")]
                        )
                    }
                    SettingsRow(
                        title: "When Paused / Idle",
                        subtitle: "Keep visible, dim softly, or auto-hide until hovered"
                    ) {
                        SettingsSegmentedControl(
                            selection: $idleMode,
                            options: [("show", "Always"), ("dim", "Dim"), ("hide", "Auto-Hide")]
                        )
                    }
                }
            }
        }
        .onChange(of: notchStyle) { _, _ in notifyLayoutChanged() }
    }

    private func notifyLayoutChanged() {
        NotificationCenter.default.post(name: .notchLayoutSettingsChanged, object: nil)
    }

    private var livePreviewCard: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                colors: [Color(red: 22 / 255, green: 24 / 255, blue: 33 / 255), Color(red: 16 / 255, green: 17 / 255, blue: 22 / 255)],
                startPoint: .top,
                endPoint: .bottom
            )
            Rectangle()
                .fill(Color.black.opacity(0.42))
                .frame(height: 22)
                .overlay(alignment: .leading) {
                    Text("Finder   File   Edit")
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.35))
                        .padding(.leading, 10)
                }

            if previewExpanded {
                expandedPreviewSample
            } else {
                collapsedPreviewSample
            }

            VStack {
                Spacer()
                HStack {
                    Text(previewSpecSummary)
                        .font(MagnetiteFont.timestamp)
                        .foregroundStyle(MagnetiteColor.textMuted)
                    Spacer()
                    SettingsSegmentedControl(
                        selection: $previewExpanded,
                        options: [(false, "Collapsed"), (true, "Expanded")]
                    )
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 8)
            }
        }
        .frame(height: 146)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
        )
    }

    private var collapsedPreviewSample: some View {
        let rim = NotchSettingsDefaults.rimColor(for: rimStyle)
        let fill = NotchSettingsDefaults.collapsedFill(for: surfaceMaterial, isPill: previewIsPill)
        let eqTint = eqStyle == "tinted" ? Color(red: 103 / 255, green: 183 / 255, blue: 209 / 255) : MagnetiteColor.textPrimary
        let radius = previewIsPill ? min(cornerRadius * 1.4, collapsedHeight / 2) : cornerRadius

        return HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 60 / 255, green: 122 / 255, blue: 150 / 255), Color(red: 20 / 255, green: 34 / 255, blue: 44 / 255)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 17, height: 17)
            Text("a little reason to be happy")
                .font(.system(size: 10.5))
                .foregroundStyle(MagnetiteColor.textPrimary)
                .lineLimit(1)
            if eqStyle != "off" {
                FourBarEqualizer(isPlaying: true, tint: eqTint)
            }
        }
        .padding(.horizontal, 10)
        .frame(width: collapsedWidth, height: collapsedHeight)
        .background(
            Group {
                if previewIsPill {
                    RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill)
                } else {
                    bottomNotchShape(radius).fill(fill)
                }
            }
        )
        .overlay {
            if previewIsPill {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(rim, lineWidth: rimStyle == "none" ? 0 : 1)
            } else {
                bottomNotchShape(radius)
                    .strokeBorder(rim, lineWidth: rimStyle == "none" ? 0 : 1)
                    .padding(.top, -2)
                    .clipped()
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
        let eqTint = eqStyle == "tinted" ? Color(red: 103 / 255, green: 183 / 255, blue: 209 / 255) : MagnetiteColor.textPrimary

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
                if eqStyle != "off" {
                    FourBarEqualizer(isPlaying: true, tint: eqTint)
                }
            }
            Capsule(style: .continuous)
                .fill(Color.white.opacity(0.14))
                .frame(height: 3.5)
                .overlay(alignment: .leading) {
                    Capsule(style: .continuous).fill(MagnetiteColor.textPrimary).frame(width: 78, height: 3.5)
                }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(width: expandedWidth * 0.72)
        .background(bottomNotchShape(18).fill(fill))
        .overlay {
            bottomNotchShape(18)
                .strokeBorder(rim, lineWidth: rimStyle == "none" ? 0 : 1)
                .padding(.top, -2)
                .clipped()
        }
        .animation(MagnetiteMotion.primitive, value: expandedWidth)
    }

    private var previewSpecSummary: String {
        if previewExpanded {
            return "Expanded · \(Int(expandedWidth))pt · \(surfaceMaterial) · rim=\(rimStyle)"
        }
        return "\(previewIsPill ? "Pill" : "Notch") · \(Int(collapsedWidth))×\(Int(collapsedHeight))pt · r=\(Int(cornerRadius))"
    }

    private func formFactorCard(id: String, label: String) -> some View {
        let isSelected = notchStyle == id
        return Button {
            withAnimation(MagnetiteMotion.primitive) { notchStyle = id }
        } label: {
            VStack(spacing: 7) {
                ZStack(alignment: .top) {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color(red: 20 / 255, green: 21 / 255, blue: 28 / 255))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                        )
                    if id == "notch" {
                        bottomNotchShape(5)
                            .fill(Color.black)
                            .overlay(bottomNotchShape(5).strokeBorder(Color.white.opacity(0.24), lineWidth: 0.75))
                            .frame(width: 44, height: 11)
                    } else if id == "pill" {
                        Capsule(style: .continuous)
                            .fill(Color(red: 12 / 255, green: 12 / 255, blue: 16 / 255))
                            .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(0.24), lineWidth: 0.75))
                            .frame(width: 50, height: 11)
                            .padding(.top, 5)
                    } else {
                        Text("Auto")
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(MagnetiteColor.textSecondary)
                            .padding(.top, 12)
                    }
                }
                .frame(height: 36)
                Text(label)
                    .font(MagnetiteFont.rowSub.weight(isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
            }
            .padding(9)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? Color.white.opacity(0.09) : Color.white.opacity(0.03))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(isSelected ? Color.white.opacity(0.45) : Color.white.opacity(0.08), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct SettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.system(size: 10.5, weight: .semibold))
                .tracking(0.5)
                .foregroundStyle(MagnetiteColor.textMuted)
                .padding(.leading, 2)
            content()
        }
    }
}

struct SettingsGroupBox<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            content()
        }
        .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Color.white.opacity(0.035)))
        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
    }
}

struct SettingsRow<Control: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let control: () -> Control

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(MagnetiteFont.rowTitle).foregroundStyle(MagnetiteColor.textPrimary)
                Text(subtitle).font(MagnetiteFont.rowSub).foregroundStyle(MagnetiteColor.textSecondary)
            }
            Spacer(minLength: 8)
            control()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.white.opacity(0.055)).frame(height: 0.5)
        }
    }
}

struct SettingsSliderRow: View {
    let title: String
    let subtitle: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let unit: String

    var body: some View {
        SettingsRow(title: title, subtitle: subtitle) {
            HStack(spacing: 8) {
                Slider(value: $value, in: range, step: step)
                    .frame(width: 124)
                    .tint(MagnetiteColor.textPrimary)
                Text("\(Int(value)) \(unit)")
                    .font(MagnetiteFont.timestamp)
                    .foregroundStyle(MagnetiteColor.textSecondary)
                    .frame(width: 46, alignment: .trailing)
            }
        }
    }
}

struct SettingsSegmentedControl<T: Hashable>: View {
    @Binding var selection: T
    let options: [(T, String)]

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.0) { value, label in
                let isSelected = selection == value
                Button {
                    withAnimation(MagnetiteMotion.primitive) { selection = value }
                } label: {
                    Text(label)
                        .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                        .foregroundStyle(isSelected ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4.5)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(isSelected ? Color.white.opacity(0.14) : .clear)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.black.opacity(0.35)))
        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75))
    }
}
