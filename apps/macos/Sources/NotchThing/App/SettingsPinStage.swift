import SwiftUI

/// Plugins-pane stage: a fake desktop whose notch wings are drop targets. Chips in the frosted
/// tray are `.draggable` plugin ids; dropping on a wing pins, dropping a pinned id on the tray unpins.
/// The row placement menu (`SettingsPluginRow`) is the equivalent non-drag path.
struct SettingsPinStage: View {
    let host: PluginHostManager
    @Binding var drag: PinDragState

    private static let maxChips = 7

    var body: some View {
        VStack(spacing: 0) {
            // The wings live in the stage's one notch (`SettingsStageNotch`); keep its room.
            Color.clear.frame(height: SettingsStageNotch.wingsSize.height)
            Spacer(minLength: 12)
            tray
            Spacer(minLength: 12)
            SettingsStageChip(text: drag.inFlight ? "Drop on a side to pin · on the tray to unpin" : "Drag a plugin onto a side to pin it")
                .animation(MagnetiteMotion.snap, value: drag.inFlight)
                .padding(.bottom, 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .dropDestination(for: String.self) { _, _ in false } isTargeted: { setFlag(\.stage, $0) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Notch preview. Drag a plugin onto a side of the notch to pin it")
    }

    private func setFlag(_ key: WritableKeyPath<PinDragState, Bool>, _ value: Bool) {
        guard drag[keyPath: key] != value else { return }
        withAnimation(MagnetiteMotion.snap) { drag[keyPath: key] = value }
    }

    // MARK: - Tray & chips

    /// Chips in rows of three so the tray fits the narrowest stage.
    private var trayRows: [[PluginManifest]] {
        let chips = Array(host.manifests.prefix(Self.maxChips))
        return stride(from: 0, to: chips.count, by: 3).map { Array(chips[$0..<min($0 + 3, chips.count)]) }
    }

    private var tray: some View {
        VStack(spacing: 6) {
            ForEach(Array(trayRows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 6) {
                    ForEach(row, id: \.id) { manifest in chip(manifest) }
                }
            }
            if host.manifests.isEmpty {
                Text("Turn on a plugin below to pin it")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.8))
                    .padding(.horizontal, 10)
                    .frame(height: 28)
            }
        }
        .padding(8)
        .background {
            let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
            // Frosted dock look: the wallpaper behind the tray is a smooth gradient, so a 14% white
            // veil reads identically to a backdrop blur without an offscreen material pass.
            ZStack {
                shape.fill(Color.white.opacity(MagnetiteMotion.reduceTransparency ? 0.22 : 0.14))
                shape.strokeBorder(Color.white.opacity(drag.tray ? 0.5 : 0.26), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.18), radius: 12, y: 6)
        }
        .dropDestination(for: String.self) { items, _ in
            guard let id = items.first else { return false }
            var changed = false
            withAnimation(MagnetiteMotion.expand) { changed = SettingsPinning.unpin(id, in: host) }
            return changed
        } isTargeted: { setFlag(\.tray, $0) }
    }

    private func chip(_ manifest: PluginManifest) -> some View {
        let pinnedSide = SettingsPinning.side(of: manifest.id, in: host)
        return Self.chipBody(manifest, fill: Color.white.opacity(0.14))
            .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(0.3), lineWidth: 0.5))
            .opacity(pinnedSide != nil ? 0.4 : 1)
            .animation(MagnetiteMotion.expand, value: pinnedSide)
            .draggable(manifest.id) { Self.chipPreview(manifest) }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(manifest.shortName), drag to pin")
            .accessibilityValue(pinnedSide.map { "Pinned \($0.rawValue)" } ?? "Not pinned")
            .accessibilityAction(named: "Pin left") { pinFromAccessibility(manifest.id, .left) }
            .accessibilityAction(named: "Pin right") { pinFromAccessibility(manifest.id, .right) }
    }

    private func pinFromAccessibility(_ id: String, _ side: PinSide) {
        withAnimation(MagnetiteMotion.expand) { _ = SettingsPinning.pin(id, to: side, in: host) }
    }

    static func chipBody(_ manifest: PluginManifest, fill: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: manifest.icon).font(.system(size: 12, weight: .medium))
            Text(manifest.shortName)
                .font(.system(size: 12, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .foregroundStyle(Color.white)
        .padding(.horizontal, 6)
        .frame(width: 84, height: 28)
        .background(Capsule(style: .continuous).fill(fill))
        .contentShape(Capsule(style: .continuous))
    }

    /// Lifted chip (`to-do-reorder`): 1.02× scale, accent ring, elevation.
    static func chipPreview(_ manifest: PluginManifest) -> some View {
        chipBody(manifest, fill: SettingsPalette.tile)
            .overlay(Capsule(style: .continuous).strokeBorder(SettingsPalette.accent, lineWidth: 1))
            .scaleEffect(MagnetiteMotion.reduceMotion ? 1 : 1.02)
            .shadow(color: .black.opacity(0.55), radius: 15, y: 8)
            .padding(16)
    }
}

/// The two pin targets inside the Plugins notch: dropping a chip on a wing pins it to that side;
/// a pinned label drags back to the tray to unpin.
struct SettingsPinWings: View {
    let host: PluginHostManager
    @Binding var drag: PinDragState

    var body: some View {
        HStack(spacing: 0) {
            wing(.left)
            Spacer(minLength: 0)
            wing(.right)
        }
    }

    private func wing(_ side: PinSide) -> some View {
        let pinned = SettingsPinning.pinnedId(side, in: host).flatMap { SettingsPinning.manifest(for: $0, in: host) }
        let targeted = drag.targetedSide == side
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: 6,
            bottomLeadingRadius: side == .left ? 10 : 6,
            bottomTrailingRadius: side == .right ? 10 : 6,
            topTrailingRadius: 6,
            style: .continuous
        )
        return ZStack {
            shape.fill(targeted ? SettingsPalette.accentSoft : Color.clear)
            shape.strokeBorder(outline(pinned: pinned != nil, targeted: targeted), lineWidth: targeted ? 1.5 : 1)
            wingContent(side, pinned: pinned, targeted: targeted)
        }
        .frame(width: 104, height: 28)
        .padding(3)
        .contentShape(Rectangle())
        .dropDestination(for: String.self) { items, _ in
            guard let id = items.first else { return false }
            withAnimation(MagnetiteMotion.expand) { _ = SettingsPinning.pin(id, to: side, in: host) }
            return SettingsPinning.pinnedId(side, in: host) == id
        } isTargeted: { setFlag(side == .left ? \.left : \.right, $0) }
        .animation(MagnetiteMotion.snap, value: targeted)
        .animation(MagnetiteMotion.snap, value: drag.inFlight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(wingAccessibilityLabel(side, pinned: pinned))
    }

    private func outline(pinned: Bool, targeted: Bool) -> Color {
        if targeted || (drag.inFlight && !pinned) { return SettingsPalette.accent }
        return pinned ? Color.clear : SettingsPalette.ink.opacity(0.14)
    }

    @ViewBuilder
    private func wingContent(_ side: PinSide, pinned: PluginManifest?, targeted: Bool) -> some View {
        Group {
            if targeted || (drag.inFlight && pinned == nil) {
                Text("Drop to pin")
                    .foregroundStyle(SettingsPalette.accent)
                    .id("drop")
            } else if let pinned {
                pinnedLabel(pinned)
                    .draggable(pinned.id) { SettingsPinStage.chipPreview(pinned) }
                    .id(pinned.id)
            } else {
                Text(side == .left ? "Left · empty" : "Right · empty")
                    .foregroundStyle(SettingsPalette.wingEmpty)
                    .id("empty")
            }
        }
        .font(.system(size: 11.5, weight: .semibold))
        .lineLimit(1)
        .transition(.settingsTextSwap)
    }

    private func pinnedLabel(_ manifest: PluginManifest) -> some View {
        HStack(spacing: 6) {
            Image(systemName: manifest.icon).font(.system(size: 12, weight: .medium))
            Text(manifest.shortName).font(.system(size: 12, weight: .semibold))
        }
        .foregroundStyle(SettingsPalette.ink)
        .frame(width: 100, height: 26)
        .contentShape(Rectangle())
    }

    private func wingAccessibilityLabel(_ side: PinSide, pinned: PluginManifest?) -> String {
        let name = side == .left ? "Left side of notch" : "Right side of notch"
        if let pinned { return "\(name), \(pinned.shortName) pinned" }
        return "\(name), empty"
    }

    private func setFlag(_ key: WritableKeyPath<PinDragState, Bool>, _ value: Bool) {
        guard drag[keyPath: key] != value else { return }
        withAnimation(MagnetiteMotion.snap) { drag[keyPath: key] = value }
    }
}

/// Heading line 2 for the Plugins pane: the line rolls to reflect real wing targeting.
struct SettingsPinPhrase: View {
    let targetedSide: PinSide?

    private var phrase: String {
        switch targetedSide {
        case .left: return "Drop to pin it on the left."
        case .right: return "Drop to pin it on the right."
        case nil: return SettingsCategory.plugins.summary
        }
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Text(SettingsCategory.plugins.summary).hidden()
            Text(phrase)
                .foregroundStyle(targetedSide == nil ? SettingsPalette.inkSoft : SettingsPalette.accent)
                .id(phrase)
                .transition(.settingsRoll)
        }
        .clipped()
        .animation(MagnetiteMotion.snap, value: phrase)
        .accessibilityElement(children: .combine)
    }
}
