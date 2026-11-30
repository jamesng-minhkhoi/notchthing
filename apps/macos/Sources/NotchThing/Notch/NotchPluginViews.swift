import SwiftUI

/// NotchOwl-style compact top pill switcher for enabled plugins inside the expanded Notch HUD.
struct NotchPluginTabBar: View {
    let pluginRuntime: PluginRuntimeCoordinator
    let onOpenPluginStore: () -> Void
    @Namespace private var tabNS

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                if pluginRuntime.musicEnabled {
                    tabButton(id: PluginRuntimeCoordinator.musicPluginId, icon: "music.note", title: "Music")
                }
                ForEach(pluginRuntime.host.manifests) { manifest in
                    tabButton(id: manifest.id, icon: manifest.icon, title: manifest.shortName)
                }
                Button(action: onOpenPluginStore) {
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(MagnetiteColor.textMuted)
                        .frame(width: 22, height: 22)
                        .background(Color.white.opacity(0.06), in: Circle())
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .help("Browse NotchThing Plugins")
            }
        }
        .padding(.bottom, 4)
    }

    private func tabButton(id: String, icon: String, title: String) -> some View {
        let isActive = pluginRuntime.activeTabId == id
        return Button {
            withAnimation(MagnetiteMotion.subviewSlide) {
                pluginRuntime.activeTabId = id
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .medium))
                Text(title)
                    .font(.system(size: 11, weight: isActive ? .semibold : .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(isActive ? Color.white : MagnetiteColor.textSecondary)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background {
                if isActive {
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.14))
                        .matchedGeometryEffect(id: "notchPluginPill", in: tabNS)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.97))
        .focusEffectDisabled()
    }
}

/// Renders the active declarative JS plugin inside the expanded Notch HUD.
struct NotchActivePluginStage: View {
    let pluginRuntime: PluginRuntimeCoordinator
    let pluginId: String

    var body: some View {
        let _ = pluginRuntime.host.renderRevision
        if let faultMessage = pluginRuntime.host.faultInfo(pluginId: pluginId) {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(Color(red: 1.0, green: 159 / 255, blue: 10 / 255))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Plugin paused after repeated errors")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(MagnetiteColor.textPrimary)
                    Text(faultMessage)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(MagnetiteColor.textMuted)
                        .lineLimit(2)
                }
                Spacer()
                Button("Reload") {
                    pluginRuntime.host.resetFault(pluginId: pluginId)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                Button("Disable") {
                    pluginRuntime.setPluginEnabled(pluginId, enabled: false)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            .padding(10)
            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .padding(.vertical, 6)
        } else if pluginId == "com.notchthing.file-shelf" {
            NotchFileShelfView(store: pluginRuntime.fileShelf) {
                pluginRuntime.host.dispatchAction(pluginId: pluginId, actionId: "clear_all")
            }
            .padding(.vertical, 4)
        } else if let node = pluginRuntime.host.renderExpanded(pluginId: pluginId) {
            NotchNodeRenderer(node: node) { actionId, payloadJSON in
                pluginRuntime.host.dispatchAction(
                    pluginId: pluginId,
                    actionId: actionId,
                    payloadJSON: payloadJSON
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 6)
        } else if pluginId.isEmpty {
            VStack(spacing: 8) {
                Text("No plugins enabled yet")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(MagnetiteColor.textPrimary)
                Text("Click + above to choose what lives in your notch")
                    .font(.system(size: 11))
                    .foregroundStyle(MagnetiteColor.textMuted)
            }
            .frame(maxWidth: .infinity, minHeight: 72)
        } else {
            Text("Plugin idle")
                .font(.system(size: 12))
                .foregroundStyle(MagnetiteColor.textMuted)
                .frame(maxWidth: .infinity, minHeight: 60)
        }
    }
}
