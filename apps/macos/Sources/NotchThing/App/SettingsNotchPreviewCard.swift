import SwiftUI

/// Fixed-height MacBook notch preview where clicking the Left or Right slot opens
/// a native macOS floating popover menu (zero card-in-card, zero chip wrapping).
struct SettingsNotchPreviewCard: View {
    let pluginRuntime: PluginRuntimeCoordinator
    let hoveredEntry: RegistryEntry?

    @State private var leftPopoverOpen = false
    @State private var rightPopoverOpen = false

    enum NotchPreviewSide: String {
        case left = "left"
        case right = "right"
    }

    private struct SlotApp: Identifiable {
        let id: String
        let name: String
        let fullName: String
        let icon: String
        let color: Color
    }

    private var activePlugins: [SlotApp] {
        var list: [SlotApp] = []
        if pluginRuntime.musicEnabled {
            list.append(SlotApp(
                id: PluginRuntimeCoordinator.musicPluginId,
                name: "Music",
                fullName: "Music Stash",
                icon: "music.note",
                color: Self.accentColor(for: PluginRuntimeCoordinator.musicPluginId)
            ))
        }
        for manifest in pluginRuntime.host.manifests {
            list.append(SlotApp(
                id: manifest.id,
                name: manifest.shortName,
                fullName: manifest.name,
                icon: manifest.icon,
                color: Self.accentColor(for: manifest.id)
            ))
        }
        return list
    }

    private func resolvedPlugin(for side: NotchPreviewSide) -> SlotApp? {
        if let hovered = hoveredEntry {
            let manifest = pluginRuntime.host.manifests.first(where: { $0.id == hovered.id })
            return SlotApp(
                id: hovered.id,
                name: manifest?.shortName ?? hovered.name,
                fullName: hovered.name,
                icon: manifest?.icon ?? "puzzlepiece.extension.fill",
                color: Self.accentColor(for: hovered.id)
            )
        }
        let host = pluginRuntime.host
        let pinnedId = side == .left ? host.pinnedLeftPluginId : host.pinnedRightPluginId
        if let pinnedId, let match = activePlugins.first(where: { $0.id == pinnedId }) {
            return match
        }
        return side == .left ? activePlugins.first : (activePlugins.dropFirst().first ?? activePlugins.first)
    }

    var body: some View {
        let leftPlugin = resolvedPlugin(for: .left)
        let rightPlugin = resolvedPlugin(for: .right)

        VStack(spacing: 12) {
            VStack(spacing: 0) {
                HStack {
                    Text("  Finder  File  Edit")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.45))
                    Spacer()
                    Text("94%  Now")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.45))
                }
                .padding(.horizontal, 14)
                .frame(height: 22)
                .background(Color.black.opacity(0.34))

                HStack(spacing: 0) {
                    slotButton(side: .left, plugin: leftPlugin, isPresented: $leftPopoverOpen)
                    HStack {
                        Circle()
                            .fill(Color(red: 28 / 255, green: 36 / 255, blue: 54 / 255))
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.5))
                            .frame(width: 7, height: 7)
                    }
                    .frame(width: 78, height: 22)
                    slotButton(side: .right, plugin: rightPlugin, isPresented: $rightPopoverOpen)
                }
                .padding(.horizontal, 9)
                .frame(height: 36)
                .background(Color.black)
                .clipShape(NotchMorphShape(topEarRadius: 8, topCornerRadius: 0, bottomRadius: 14))
                .overlay(
                    NotchMorphShape(topEarRadius: 8, topCornerRadius: 0, bottomRadius: 14, closeTop: false, inset: 0.5)
                        .stroke(Color.white.opacity(0.16), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.55), radius: 14, y: 6)
                .padding(.top, -19)
            }

            captionText
                .font(.system(size: 11.5))
                .foregroundStyle(Color.white.opacity(0.58))
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(height: 18)
                .padding(.horizontal, 16)
        }
        .padding(.bottom, 13)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [Color(red: 22 / 255, green: 27 / 255, blue: 42 / 255), Color(red: 14 / 255, green: 17 / 255, blue: 27 / 255)],
                startPoint: .top,
                endPoint: .bottom
            ),
            in: RoundedRectangle(cornerRadius: 13, style: .continuous)
        )
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(Color.white.opacity(0.09), lineWidth: 1)
        )
        .animation(MagnetiteMotion.primitive, value: hoveredEntry?.id)
    }

    private func slotButton(side: NotchPreviewSide, plugin: SlotApp?, isPresented: Binding<Bool>) -> some View {
        Button {
            isPresented.wrappedValue.toggle()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: plugin?.icon ?? "circle.fill")
                    .font(.system(size: 10, weight: .semibold))
                Text(plugin?.name ?? "Auto")
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: 7.5, weight: .bold))
                    .opacity(0.55)
            }
            .foregroundStyle(plugin?.color ?? Color.white.opacity(0.82))
            .padding(.horizontal, 9)
            .padding(.vertical, 4.5)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(isPresented.wrappedValue ? Color.white.opacity(0.15) : Color.white.opacity(0.07))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(isPresented.wrappedValue ? Color.white.opacity(0.45) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.96))
        .focusEffectDisabled()
        .popover(isPresented: isPresented, arrowEdge: .bottom) {
            slotPopoverContent(for: side, isPresented: isPresented)
        }
    }

    private func slotPopoverContent(for side: NotchPreviewSide, isPresented: Binding<Bool>) -> some View {
        let currentId = side == .left ? pluginRuntime.host.pinnedLeftPluginId : pluginRuntime.host.pinnedRightPluginId
        return VStack(alignment: .leading, spacing: 2) {
            Text(side == .left ? "LEFT NOTCH SLOT" : "RIGHT NOTCH SLOT")
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.5)
                .foregroundStyle(MagnetiteColor.textMuted)
                .padding(.horizontal, 8)
                .padding(.top, 6)
                .padding(.bottom, 4)

            popoverRow(title: "Automatic", icon: "sparkles", color: MagnetiteColor.textSecondary, selected: currentId == nil) {
                assignSlot(side: side, pluginId: nil)
                isPresented.wrappedValue = false
            }

            Rectangle()
                .fill(SettingsPalette.divider)
                .frame(height: 0.75)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)

            ForEach(activePlugins) { plugin in
                popoverRow(title: plugin.fullName, icon: plugin.icon, color: plugin.color, selected: currentId == plugin.id) {
                    assignSlot(side: side, pluginId: plugin.id)
                    isPresented.wrappedValue = false
                }
            }
        }
        .padding(6)
        .frame(width: 210)
        .preferredColorScheme(.dark)
    }

    private func popoverRow(title: String, icon: String, color: Color, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(color)
                    .frame(width: 18, height: 18)
                    .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                Text(title)
                    .font(.system(size: 12, weight: selected ? .semibold : .regular))
                    .foregroundStyle(MagnetiteColor.textPrimary)
                    .lineLimit(1)
                Spacer()
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5.5)
            .background(selected ? Color.white.opacity(0.08) : Color.clear, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
        .focusEffectDisabled()
    }

    private func assignSlot(side: NotchPreviewSide, pluginId: String?) {
        if side == .left {
            pluginRuntime.host.pinnedLeftPluginId = pluginId
        } else {
            pluginRuntime.host.pinnedRightPluginId = pluginId
        }
    }

    @ViewBuilder
    private var captionText: some View {
        if let hovered = hoveredEntry {
            Text("Previewing \(hovered.name) — \(hovered.description)")
        } else if leftPopoverOpen {
            Text("Choose which plugin is pinned to the left side of your notch.")
        } else if rightPopoverOpen {
            Text("Choose which plugin is pinned to the right side of your notch.")
        } else {
            Text("Click either side of the notch to pin a plugin, or hover a plugin below to preview.")
        }
    }

    static func accentColor(for id: String) -> Color {
        switch id {
        case "com.notchthing.music": return Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255)
        case "com.notchthing.focus-timer": return Color(red: 1.0, green: 159 / 255, blue: 10 / 255)
        case "com.notchthing.agent-monitor": return Color(red: 191 / 255, green: 90 / 255, blue: 242 / 255)
        case "com.notchthing.file-shelf": return Color(red: 90 / 255, green: 200 / 255, blue: 250 / 255)
        case "com.notchthing.quick-notes": return Color(red: 255 / 255, green: 214 / 255, blue: 10 / 255)
        case "com.notchthing.world-clock": return Color(red: 100 / 255, green: 210 / 255, blue: 255 / 255)
        case "com.notchthing.habit-tracker": return Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255)
        default: return Color(red: 129 / 255, green: 140 / 255, blue: 248 / 255)
        }
    }
}
