import SwiftUI

/// Consumer-friendly mini MacBook notch preview where clicking the Left or Right side
/// lets everyday users pin any app — or hover an app row below to preview it live.
struct SettingsNotchPreviewCard: View {
    let pluginRuntime: PluginRuntimeCoordinator
    let hoveredEntry: RegistryEntry?

    @State private var editingSide: NotchPreviewSide?

    enum NotchPreviewSide: String {
        case left = "left"
        case right = "right"
    }

    private var activeApps: [(id: String, name: String, icon: String, color: Color)] {
        var list: [(id: String, name: String, icon: String, color: Color)] = []
        if pluginRuntime.musicEnabled {
            list.append((
                id: PluginRuntimeCoordinator.musicPluginId,
                name: "Music",
                icon: "music.note",
                color: Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255)
            ))
        }
        for manifest in pluginRuntime.host.manifests {
            let tint = SettingsNotchPreviewCard.accentColor(for: manifest.id)
            list.append((id: manifest.id, name: manifest.shortName, icon: manifest.icon, color: tint))
        }
        return list
    }

    private func resolvedApp(for side: NotchPreviewSide) -> (id: String, name: String, icon: String, color: Color)? {
        if let hovered = hoveredEntry {
            let manifest = pluginRuntime.host.manifests.first(where: { $0.id == hovered.id })
            return (
                id: hovered.id,
                name: manifest?.shortName ?? hovered.name,
                icon: manifest?.icon ?? "puzzlepiece.extension.fill",
                color: Self.accentColor(for: hovered.id)
            )
        }
        let host = pluginRuntime.host
        if host.collapsedMode == .userPinned {
            let pinnedId = side == .left ? host.pinnedLeftPluginId : host.pinnedRightPluginId
            if let pinnedId, let match = activeApps.first(where: { $0.id == pinnedId }) {
                return match
            }
        }
        return side == .left ? activeApps.first : (activeApps.dropFirst().first ?? activeApps.first)
    }

    var body: some View {
        let leftApp = resolvedApp(for: .left)
        let rightApp = resolvedApp(for: .right)

        VStack(spacing: 12) {
            // Simulated macOS menu bar + centered clickable notch
            VStack(spacing: 0) {
                HStack {
                    Text("  Finder  File  Edit")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.42))
                    Spacer()
                    Text("94%  Now")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.42))
                }
                .padding(.horizontal, 14)
                .padding(.top, 7)

                HStack(spacing: 0) {
                    slotButton(side: .left, app: leftApp)
                    HStack {
                        Circle()
                            .fill(Color(red: 28 / 255, green: 36 / 255, blue: 54 / 255))
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.5))
                            .frame(width: 7, height: 7)
                    }
                    .frame(width: 86, height: 22)
                    slotButton(side: .right, app: rightApp)
                }
                .padding(.horizontal, 8)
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

            if let side = editingSide {
                inlineSlotPicker(for: side)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }

            captionText
                .font(.system(size: 11.5))
                .foregroundStyle(Color.white.opacity(0.72))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
        }
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [Color(red: 27 / 255, green: 34 / 255, blue: 54 / 255), Color(red: 16 / 255, green: 19 / 255, blue: 30 / 255)],
                startPoint: .top,
                endPoint: .bottom
            ),
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.5)
        )
        .animation(MagnetiteMotion.morph, value: editingSide)
        .animation(MagnetiteMotion.morph, value: hoveredEntry?.id)
    }

    private func slotButton(side: NotchPreviewSide, app: (id: String, name: String, icon: String, color: Color)?) -> some View {
        let isEditing = editingSide == side
        return Button {
            withAnimation(MagnetiteMotion.morph) {
                editingSide = (editingSide == side) ? nil : side
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: app?.icon ?? "circle.fill")
                    .font(.system(size: 10.5, weight: .semibold))
                Text(app?.name ?? "Auto")
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(app?.color ?? Color.white.opacity(0.8))
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(isEditing ? Color.accentColor.opacity(0.28) : Color.white.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(isEditing ? Color.accentColor : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .focusEffectDisabled()
        .help("Click to choose what appears on the \(side.rawValue) side")
    }

    private func inlineSlotPicker(for side: NotchPreviewSide) -> some View {
        let currentId = side == .left ? pluginRuntime.host.pinnedLeftPluginId : pluginRuntime.host.pinnedRightPluginId
        return HStack(spacing: 6) {
            Text(side == .left ? "Left side:" : "Right side:")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(MagnetiteColor.textMuted)
            pickerChip(title: "Automatic", icon: nil, selected: currentId == nil) {
                assignSlot(side: side, pluginId: nil)
            }
            ForEach(activeApps, id: \.id) { app in
                pickerChip(title: app.name, icon: app.icon, selected: currentId == app.id) {
                    assignSlot(side: side, pluginId: app.id)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color(red: 28 / 255, green: 28 / 255, blue: 38 / 255), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.white.opacity(0.14), lineWidth: 0.5))
    }

    private func pickerChip(title: String, icon: String?, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let icon {
                    Image(systemName: icon).font(.system(size: 10, weight: .semibold))
                }
                Text(title).font(.system(size: 11, weight: selected ? .semibold : .medium))
            }
            .foregroundStyle(selected ? .white : Color.white.opacity(0.78))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(selected ? Color.accentColor : Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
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
        if pluginRuntime.host.pinnedLeftPluginId == nil && pluginRuntime.host.pinnedRightPluginId == nil {
            pluginRuntime.host.collapsedMode = .smartPriority
        } else {
            pluginRuntime.host.collapsedMode = .userPinned
        }
        editingSide = nil
    }

    @ViewBuilder
    private var captionText: some View {
        if let hovered = hoveredEntry {
            Text("Previewing \(hovered.name) — \(hovered.description)")
        } else if let side = editingSide {
            Text("Pick which app you want pinned to the \(side.rawValue) side of your notch.")
        } else {
            Text("Click the left or right side of the notch above to pin an app — or hover any app below to preview it.")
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
