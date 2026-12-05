import SwiftUI

/// Settings sidebar: inline search (⌘F), labelled sections, and the app identity footer
/// (logo, version, the same update status the Updates pane shows).
struct SettingsSidebar: View {
    let selection: SettingsCategory
    let categories: [SettingsCategory]
    @Binding var searchText: String
    let updateManager: UpdateManager
    let onSelect: (SettingsCategory) -> Void

    @AppStorage(AppIconManager.defaultsKey) private var iconChoice = AppIconChoice.paper.rawValue
    @FocusState private var searchFocused: Bool
    @State private var hovered: SettingsCategory?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            searchField.padding(.bottom, 12)
            ForEach(categories) { item($0) }
            if categories.isEmpty {
                Text("No matching settings")
                    .font(.system(size: 12))
                    .foregroundStyle(SettingsPalette.muted)
                    .padding(.horizontal, 10)
            }
            Spacer(minLength: 12)
            identity
        }
        .padding(.top, 48)
        .padding(.horizontal, 12)
        .padding(.bottom, 14)
        .frame(width: 184)
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Settings sections")
    }

    private var searchField: some View {
        HStack(spacing: 7) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(SettingsPalette.muted)
            TextField("Search", text: $searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 12))
                .foregroundStyle(SettingsPalette.ink)
                .focused($searchFocused)
                .onSubmit { if let first = categories.first { onSelect(first) } }
                .onExitCommand { searchText = ""; searchFocused = false }
            if !searchText.isEmpty {
                Button { searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill").font(.system(size: 11)).foregroundStyle(SettingsPalette.muted)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 9)
        .frame(height: 28)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(SettingsPalette.segmentTrack))
        .background {
            Button("Search settings") { searchFocused = true }
                .keyboardShortcut("f", modifiers: .command)
                .opacity(0)
                .accessibilityHidden(true)
        }
    }

    private func item(_ category: SettingsCategory) -> some View {
        let isSelected = selection == category
        let hasBadge = category == .updates && updateManager.availableVersion != nil
        return Button { onSelect(category) } label: {
            HStack(spacing: 10) {
                Image(systemName: category.icon)
                    .font(.system(size: 14, weight: .regular))
                    .frame(width: 18)
                Text(category.rawValue)
                    .font(.system(size: 13, weight: isSelected ? .medium : .regular))
                Spacer(minLength: 0)
                if hasBadge { Circle().fill(SettingsPalette.accent).frame(width: 6, height: 6) }
            }
            .foregroundStyle(isSelected ? SettingsPalette.ink : SettingsPalette.railInactive)
            .padding(.horizontal, 10)
            .frame(height: 30)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? SettingsPalette.railActive : (hovered == category ? SettingsPalette.ink.opacity(0.04) : .clear))
            )
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.98))
        .focusEffectDisabled()
        .accessibilityLabel(hasBadge ? "\(category.rawValue), update available" : category.rawValue)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .animation(MagnetiteMotion.primitive, value: isSelected)
        .onHover { hovering in
            withAnimation(MagnetiteMotion.primitive) {
                hovered = hovering ? category : (hovered == category ? nil : hovered)
            }
        }
    }

    /// Same wording as the Updates pane, so the two never disagree.
    static func statusLine(_ updateManager: UpdateManager) -> String {
        switch updateManager.status {
        case .available(let version, _, _, _, _): return "Update \(version) available"
        case .checking: return "Checking…"
        case .upToDate: return "Up to date"
        case .error: return "Couldn’t check"
        case .idle: return updateManager.lastCheckedLabel
        }
    }

    private var identity: some View {
        Button { onSelect(.updates) } label: {
            HStack(spacing: 10) {
                Image(nsImage: AppIconManager.logo)
                    .resizable().interpolation(.high)
                    .frame(width: 28, height: 28)
                    .id(iconChoice)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text("NotchThing \(updateManager.currentShortVersion)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(SettingsPalette.ink)
                    Text(Self.statusLine(updateManager))
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(updateManager.availableVersion == nil ? SettingsPalette.muted : SettingsPalette.accent)
                }
                .lineLimit(1)
            }
            .padding(.horizontal, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusEffectDisabled()
        .help("Updates")
    }
}
