import SwiftUI

/// Appearance's live preview on the Settings stage, drawn from the same settings the controls
/// column edits. The collapsed notch itself is the stage's one notch (`SettingsStageNotch`);
/// this view draws only what replaces it: the floating pill or the open HUD.
struct SettingsAppearanceStage: View {
    @AppStorage(NotchSettingsKey.notchStyle) private var notchStyle = NotchSettingsDefaults.notchStyle
    @AppStorage(NotchSettingsKey.collapsedWidth) private var collapsedWidth = NotchSettingsDefaults.collapsedWidth
    @AppStorage(NotchSettingsKey.collapsedHeight) private var collapsedHeight = NotchSettingsDefaults.collapsedHeight
    @AppStorage(NotchSettingsKey.cornerRadius) private var cornerRadius = NotchSettingsDefaults.cornerRadius
    @AppStorage(NotchSettingsKey.pillTopOffset) private var pillTopOffset = NotchSettingsDefaults.pillTopOffset
    @AppStorage(NotchSettingsKey.horizontalOffset) private var horizontalOffset = NotchSettingsDefaults.horizontalOffset
    @AppStorage(NotchSettingsKey.expandedWidth) private var expandedWidth = NotchSettingsDefaults.expandedWidth
    @AppStorage(NotchSettingsKey.surfaceMaterial) private var surfaceMaterial = NotchSettingsDefaults.surfaceMaterial
    @AppStorage(NotchSettingsKey.rimStyle) private var rimStyle = NotchSettingsDefaults.rimStyle
    @AppStorage(NotchSettingsKey.idleMode) private var idleMode = NotchSettingsDefaults.idleMode
    @AppStorage(NotchSettingsKey.hudGlowStyle) private var hudGlowStyle = NotchSettingsDefaults.hudGlowStyle
    @AppStorage(NotchSettingsKey.auraColorOverride) private var auraColorOverride = NotchSettingsDefaults.auraColorOverride

    @Binding var previewExpanded: Bool
    var styles = StyleStore.shared

    /// The style being looked at, or the one in use.
    private var shown: NotchStyle { styles.preview ?? styles.active }

    private var previewIsPill: Bool { notchStyle == "pill" }

    var body: some View {
        ZStack(alignment: .top) {
            ZStack(alignment: .top) {
                if previewExpanded, !shown.isStandard {
                    StylePreviewHUD(look: shown).transition(MagnetiteMotion.silkContentTransition)
                } else if previewExpanded {
                    expandedPreviewSample.transition(MagnetiteMotion.silkContentTransition)
                } else if previewIsPill {
                    pillPreviewSample.transition(MagnetiteMotion.silkContentTransition)
                }
            }
            .animation(MagnetiteMotion.subviewSlide, value: previewExpanded)
            .animation(MagnetiteMotion.subviewSlide, value: previewIsPill)

            VStack(spacing: 10) {
                Spacer()
                SettingsStageChip(text: previewExpanded
                    ? (styleLabel ?? "\(Int(expandedWidth)) pt · \(surfaceLabel)")
                    : "\(Int(collapsedWidth)) × \(Int(collapsedHeight)) pt · r\(Int(cornerRadius))")
                    .contentTransition(.numericText())
                    .animation(MagnetiteMotion.snap, value: collapsedWidth)
                    .animation(MagnetiteMotion.snap, value: collapsedHeight)
                    .animation(MagnetiteMotion.snap, value: cornerRadius)
                    .animation(MagnetiteMotion.snap, value: expandedWidth)
                SettingsSegmentedControl(
                    selection: $previewExpanded,
                    options: [(false, "Collapsed"), (true, "Expanded")]
                )
                .background(Capsule(style: .continuous).fill(Color.black.opacity(0.28)))
            }
            .padding(.bottom, 16)
        }
        .onChange(of: shown.id, initial: true) { _, id in
            if id != NotchStyle.standard.id { withAnimation(MagnetiteMotion.subviewSlide) { previewExpanded = true } }
        }
    }

    private var styleLabel: String? {
        guard !shown.isStandard else { return nil }
        if styles.isEditing { return "\(shown.name) · editing" }
        return styles.preview == nil ? "\(shown.name) · in use" : "\(shown.name) · preview only"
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
        case "blue": return MagnetiteColor.accentBlue
        case "purple": return MagnetiteColor.accentPurple
        case "amber": return MagnetiteColor.accentAmber
        case "green": return MagnetiteColor.equalizerGreen
        default: return Color(red: 99 / 255, green: 102 / 255, blue: 241 / 255)
        }
    }


    private var pillPreviewSample: some View {
        let rim = NotchSettingsDefaults.rimColor(for: rimStyle)
        let fill = NotchSettingsDefaults.collapsedFill(for: surfaceMaterial, isPill: true)
        let radius = min(cornerRadius * 1.4, collapsedHeight / 2)
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)

        return SettingsNotchLiveSample(tint: shown.closedAccent)
            .padding(.horizontal, 10)
            .frame(width: collapsedWidth, height: collapsedHeight)
            .background(shape.fill(fill))
            .overlay(shape.strokeBorder(rim, lineWidth: rimStyle == "none" ? 0 : 1))
            .padding(.top, pillTopOffset)
            .offset(x: max(-96, min(96, horizontalOffset * 0.28)))
            .opacity(idleMode == "dim" ? 0.62 : (idleMode == "hide" ? 0.25 : 1.0))
            .animation(MagnetiteMotion.primitive, value: collapsedWidth)
            .animation(MagnetiteMotion.primitive, value: collapsedHeight)
            .animation(MagnetiteMotion.primitive, value: cornerRadius)
            .animation(MagnetiteMotion.primitive, value: pillTopOffset)
            .animation(MagnetiteMotion.primitive, value: horizontalOffset)
    }

    private var expandedPreviewSample: some View {
        let rim = NotchSettingsDefaults.rimColor(for: rimStyle)
        let fill = NotchSettingsDefaults.collapsedFill(for: surfaceMaterial, isPill: false)

        return VStack(spacing: 8) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(LinearGradient(colors: [Color(red: 60 / 255, green: 122 / 255, blue: 150 / 255), Color(red: 20 / 255, green: 34 / 255, blue: 44 / 255)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 32, height: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text("a little reason to be happy")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(SettingsPalette.ink)
                        .lineLimit(1)
                    Text("Sailence · YouTube")
                        .font(.system(size: 10))
                        .foregroundStyle(SettingsPalette.muted)
                }
                Spacer()
                FourBarEqualizer(isPlaying: true, tint: MagnetiteColor.equalizerGreen)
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

/// The collapsed live activity drawn inside the notch or pill preview.
struct SettingsNotchLiveSample: View {
    var tint = MagnetiteColor.equalizerGreen

    var body: some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 60 / 255, green: 122 / 255, blue: 150 / 255), Color(red: 20 / 255, green: 34 / 255, blue: 44 / 255)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 17, height: 17)
            Text("a little reason to be happy")
                .font(.system(size: 10.5))
                .foregroundStyle(SettingsPalette.ink)
                .lineLimit(1)
            FourBarEqualizer(isPlaying: true, tint: tint)
        }
    }
}
