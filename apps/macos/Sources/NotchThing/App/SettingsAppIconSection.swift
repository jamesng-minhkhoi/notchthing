import SwiftUI

/// Appearance › App Icon: three tile cards; Paper is the default.
struct SettingsAppIconSection: View {
    @AppStorage(AppIconManager.defaultsKey) private var choice = AppIconChoice.paper.rawValue
    @State private var writeFailed = false

    var body: some View {
        SettingsSection(
            title: "App Icon",
            footnote: writeFailed
                ? "Couldn’t update the Finder icon. It still changes inside NotchThing."
                : "Changes NotchThing’s icon in Finder."
        ) {
            HStack(spacing: 8) {
                ForEach(AppIconChoice.allCases) { option in
                    SettingsVisualCard(label: option.label, isSelected: choice == option.rawValue) {
                        guard choice != option.rawValue else { return }
                        withAnimation(MagnetiteMotion.snap) { choice = option.rawValue }
                        writeFailed = !AppIconManager.select(option)
                    } thumbnail: {
                        if let image = option.image {
                            Image(nsImage: image).resizable().interpolation(.high).frame(width: 40, height: 40)
                        } else {
                            Image(systemName: "app.dashed").font(.system(size: 22)).foregroundStyle(SettingsPalette.muted)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }
}
