import AppKit
import SwiftUI

/// Onboarding wiring: setup window (steps 1–2), then the coach card on the real notch (3–5).
extension AppCoordinator {
    func openOnboarding() {
        endTour(animated: false)
        onboardingController.show(pluginRuntime: pluginRuntime) { [weak self] in
            Task { @MainActor [weak self] in
                // Let the window's system close fade finish before the card grows from the notch.
                try? await Task.sleep(for: .milliseconds(220))
                self?.startTour()
            }
        }
    }

    func startTour() {
        let style = NotchSettingsDefaults.string(forKey: NotchSettingsKey.notchStyle, fallback: NotchSettingsDefaults.notchStyle)
        let entries = pluginRuntime.registryEntries.filter { pluginRuntime.isPluginEnabled($0.id) }
        let tour = OnboardingTour(windowState: windowState, context: .init(
            isPill: !NotchLayoutGeometry.useNotchStyle(notchStyle: style, hasHardwareNotch: windowState.hasHardwareNotch),
            hoverToExpand: UserDefaults.standard.object(forKey: "nmp.hoverToExpand") as? Bool ?? true,
            hasDropTarget: pluginRuntime.hasDropTarget,
            canTrySample: pluginRuntime.musicEnabled,
            enabledCount: entries.count
        ))
        tour.onTrySample = { [weak self] in
            guard let url = URL(string: "https://www.youtube.com/watch?v=HjdwKU5z8zk") else { return }
            Task { @MainActor [weak self] in await self?.ingest(DroppedContent(urls: [url]), to: .folder(LibraryStore.defaultFolder)) }
        }
        tour.onOpenSettings = { [weak self] in
            self?.openSettings()
            NotificationCenter.default.post(name: Notification.Name("nt.selectPluginsTab"), object: nil)
        }
        tour.onTrustGranted = { [weak self] in self?.pluginRuntime.refreshShortcutMonitors() }
        tour.onEnd = { [weak self] in self?.endTour(animated: true) }
        withAnimation(MagnetiteMotion.sequoiaSnappy) { windowState.coach = tour }
        notchController.repositionPanels() // grows the panel downward so the card fits under the HUD
        notchController.panel?.orderFrontRegardless()
        tour.start()
    }

    func endTour(animated: Bool) {
        guard let tour = windowState.coach else { return }
        tour.finish()
        guard animated else {
            windowState.coach = nil
            notchController.repositionPanels()
            return
        }
        withAnimation(.easeOut(duration: 0.18)) { windowState.coach = nil }
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(200))
            if self?.windowState.coach == nil { self?.notchController.repositionPanels() }
        }
    }
}

extension PluginRuntimeCoordinator {
    /// True when a drop on the notch has somewhere to go (music, or a plugin declaring drop types).
    var hasDropTarget: Bool {
        musicEnabled || host.manifests.contains { !($0.dropTypes ?? []).isEmpty }
    }
}
