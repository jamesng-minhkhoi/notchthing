import SwiftUI

/// The Settings stage's one notch (ui-ux-guidelines §5, single continuous silhouette). It sits
/// above the pane content that swaps, stays pinned to the stage's top edge and morphs its size;
/// only what sits in or under it dissolves. Panes never draw a notch of their own.
struct SettingsStageNotch: View {
    let category: SettingsCategory
    let host: PluginHostManager
    @Binding var drag: PinDragState
    /// Appearance is previewing the open HUD: that sample draws its own shape.
    let appearanceExpanded: Bool
    let styles: StyleStore

    @AppStorage(NotchSettingsKey.notchStyle) private var notchStyle = NotchSettingsDefaults.notchStyle
    @AppStorage(NotchSettingsKey.collapsedWidth) private var collapsedWidth = NotchSettingsDefaults.collapsedWidth
    @AppStorage(NotchSettingsKey.collapsedHeight) private var collapsedHeight = NotchSettingsDefaults.collapsedHeight
    @AppStorage(NotchSettingsKey.cornerRadius) private var cornerRadius = NotchSettingsDefaults.cornerRadius
    @AppStorage(NotchSettingsKey.surfaceMaterial) private var surfaceMaterial = NotchSettingsDefaults.surfaceMaterial
    @AppStorage(NotchSettingsKey.rimStyle) private var rimStyle = NotchSettingsDefaults.rimStyle
    @AppStorage(NotchSettingsKey.idleMode) private var idleMode = NotchSettingsDefaults.idleMode

    /// Plugins needs room for two pin wings (2 × 110 pt inside the 7 pt ears).
    static let wingsSize = CGSize(width: 320, height: 34)
    static let earRadius: CGFloat = 7

    private var showsWings: Bool { category == .plugins }
    /// Appearance previews the person's surface, rim and idle look; every other pane is plain OLED black.
    private var isStyled: Bool { category == .appearance }
    /// Appearance draws the pill or the open HUD itself, so the notch steps aside there.
    private var isHidden: Bool { isStyled && (notchStyle == "pill" || appearanceExpanded) }

    private var size: CGSize {
        showsWings ? Self.wingsSize : CGSize(width: collapsedWidth + Self.earRadius * 2, height: collapsedHeight)
    }

    private var fill: Color {
        isStyled ? NotchSettingsDefaults.collapsedFill(for: surfaceMaterial, isPill: false) : .black
    }

    private var restingOpacity: Double {
        guard isStyled else { return 1 }
        switch idleMode {
        case "dim": return 0.62
        case "hide": return 0.25
        default: return 1
        }
    }

    var body: some View {
        let radius = showsWings ? 13 : cornerRadius
        NotchEarShape(topEarRadius: Self.earRadius, bottomRadius: radius)
            .fill(fill)
            .overlay {
                if isStyled && rimStyle != "none" {
                    NotchEarShape(topEarRadius: Self.earRadius, bottomRadius: radius, closeTop: false, inset: 0.5)
                        .stroke(NotchSettingsDefaults.rimColor(for: rimStyle), lineWidth: 1)
                }
            }
            // Wings keep their width while the notch shrinks; clip so they never spill onto the wallpaper.
            .overlay { content.clipShape(NotchEarShape(topEarRadius: Self.earRadius, bottomRadius: radius)) }
            .frame(width: size.width, height: size.height)
            .opacity(isHidden ? 0 : restingOpacity)
            .allowsHitTesting(showsWings)
            .animation(MagnetiteMotion.morph, value: category)
            .animation(MagnetiteMotion.subviewSlide, value: isHidden)
            .animation(MagnetiteMotion.primitive, value: collapsedWidth)
            .animation(MagnetiteMotion.primitive, value: collapsedHeight)
            .animation(MagnetiteMotion.primitive, value: cornerRadius)
    }

    @ViewBuilder private var content: some View {
        ZStack {
            if isStyled && !isHidden { // its equalizer would keep running behind the open preview
                SettingsNotchLiveSample(tint: (styles.preview ?? styles.active).closedAccent)
                    .padding(.horizontal, 17)
                    .transition(MagnetiteMotion.silkContentTransition)
            }
            if showsWings {
                SettingsPinWings(host: host, drag: $drag)
                    .padding(.horizontal, Self.earRadius)
                    .transition(MagnetiteMotion.silkContentTransition)
            }
        }
        .animation(MagnetiteMotion.morph, value: category)
    }
}
