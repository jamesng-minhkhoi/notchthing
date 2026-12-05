import SwiftUI

/// Right-hand stage of the setup window: the Settings wallpaper with a pure-black notch that
/// previews what the person just chose. Step 1 shows Overview; step 2 the collapsed notch or pill.
struct OnboardingSetupStage: View {
    let step: Int
    let isPill: Bool
    let pluginRuntime: PluginRuntimeCoordinator
    let entries: [RegistryEntry]

    private var enabled: [RegistryEntry] { entries.filter { pluginRuntime.isPluginEnabled($0.id) } }

    /// Appearance's preview swap (blur 4, scale .96).
    private var previewTransition: AnyTransition {
        guard !MagnetiteMotion.reduceMotion else { return .opacity }
        return .modifier(
            active: BlurDissolveModifier(opacity: 0, blur: 4, scale: 0.96),
            identity: BlurDissolveModifier(opacity: 1, blur: 0, scale: 1.0)
        )
    }

    var body: some View {
        ZStack(alignment: .top) {
            SettingsWallpaper()
            ZStack(alignment: .top) {
                if step == 1 {
                    overview.transition(previewTransition)
                } else {
                    collapsed.transition(previewTransition)
                }
            }
            .animation(MagnetiteMotion.subviewSlide, value: step)
            .animation(MagnetiteMotion.subviewSlide, value: isPill)
            VStack {
                Spacer()
                chip
            }
            .padding(.bottom, 16)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(step == 1 ? "Preview: \(enabled.count) plugins in Overview" : "Preview: \(isPill ? "floating pill" : "notch")")
    }

    private func symbol(_ entry: RegistryEntry) -> String {
        pluginRuntime.manifestForOptions(entry: entry)?.icon ?? "puzzlepiece.extension"
    }

    private var overview: some View {
        HStack(spacing: 6) {
            ForEach(enabled.prefix(4)) { entry in
                VStack(alignment: .leading) {
                    Image(systemName: symbol(entry)).font(.system(size: 12, weight: .medium))
                    Spacer()
                    Text(entry.shortName ?? entry.name).font(.system(size: 10, weight: .semibold)).lineLimit(1)
                }
                .foregroundStyle(SettingsPalette.ink)
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: 70)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(red: 14 / 255, green: 15 / 255, blue: 13 / 255)))
                .transition(MagnetiteMotion.silkContentTransition)
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 34)
        .padding(.bottom, 10)
        .frame(width: 316)
        .frame(minHeight: 44)
        .background(UnevenRoundedRectangle(bottomLeadingRadius: 18, bottomTrailingRadius: 18, style: .continuous).fill(.black))
        .shadow(color: .black.opacity(0.45), radius: 15, y: 14)
    }

    private var collapsed: some View {
        let wings = enabled.prefix(2).map(symbol)
        return HStack {
            Image(systemName: wings.first ?? "music.note")
            Spacer()
            Image(systemName: wings.dropFirst().first ?? wings.first ?? "timer")
        }
        .font(.system(size: 11, weight: .semibold))
        .foregroundStyle(SettingsPalette.accent)
        .padding(.horizontal, 12)
        .frame(width: 220, height: 30)
        .background {
            if isPill {
                Capsule(style: .continuous).fill(.black)
            } else {
                UnevenRoundedRectangle(bottomLeadingRadius: 13, bottomTrailingRadius: 13, style: .continuous).fill(.black)
            }
        }
        .padding(.top, isPill ? 34 : 0)
    }

    private var chip: some View {
        Group {
            if step == 1 {
                Text("\(enabled.count) on · ⌥N opens Overview")
                    .contentTransition(MagnetiteMotion.reduceMotion ? .identity : .numericText())
                    .animation(MagnetiteMotion.snap, value: enabled.count)
            } else {
                Text("Next · a short tour on your real notch")
            }
        }
        .font(.system(size: 11, design: .monospaced))
        .foregroundStyle(SettingsPalette.ink)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(.black.opacity(0.72)))
    }
}
