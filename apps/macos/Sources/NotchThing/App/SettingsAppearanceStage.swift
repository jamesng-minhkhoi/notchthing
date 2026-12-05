import SwiftUI

/// Appearance's live preview on the Settings stage: the collapsed notch or pill, or the open
/// HUD, drawn from the same settings the controls column edits.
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

    @State private var previewExpanded = false

    private var previewIsPill: Bool { notchStyle == "pill" }

    var body: some View {
        ZStack(alignment: .top) {
            ZStack(alignment: .top) {
                if previewExpanded {
                    expandedPreviewSample.transition(.settingsStageSwap)
                } else {
                    collapsedPreviewSample.transition(.settingsStageSwap)
                }
            }
            .animation(MagnetiteMotion.subviewSlide, value: previewExpanded)

            VStack(spacing: 10) {
                Spacer()
                SettingsStageChip(text: previewExpanded
                    ? "\(Int(expandedWidth)) pt · \(surfaceLabel)"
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


    private var collapsedPreviewSample: some View {
        let rim = NotchSettingsDefaults.rimColor(for: rimStyle)
        let fill = NotchSettingsDefaults.collapsedFill(for: surfaceMaterial, isPill: previewIsPill)
        let radius = previewIsPill ? min(cornerRadius * 1.4, collapsedHeight / 2) : cornerRadius

        return HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 60 / 255, green: 122 / 255, blue: 150 / 255), Color(red: 20 / 255, green: 34 / 255, blue: 44 / 255)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 17, height: 17)
            Text("a little reason to be happy")
                .font(.system(size: 10.5))
                .foregroundStyle(SettingsPalette.ink)
                .lineLimit(1)
            FourBarEqualizer(isPlaying: true, tint: MagnetiteColor.equalizerGreen)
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
        .offset(x: previewIsPill ? max(-96, min(96, horizontalOffset * 0.28)) : 0)
        .opacity(idleMode == "dim" ? 0.62 : (idleMode == "hide" ? 0.25 : 1.0))
        .animation(MagnetiteMotion.primitive, value: notchStyle)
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
