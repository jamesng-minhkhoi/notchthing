import Foundation

/// Side of the collapsed notch a plugin can be pinned to.
enum PinSide: String, CaseIterable, Sendable {
    case left, right
}

/// Live drag-targeting flags for the Settings pin stage. Nested drop destinations hand
/// targeting to the innermost one, so "in flight" is the OR of every zone.
struct PinDragState: Equatable {
    var stage = false
    var left = false
    var right = false
    var tray = false

    var inFlight: Bool { stage || left || right || tray }
    var targetedSide: PinSide? { left ? .left : (right ? .right : nil) }
}

/// Pin / unpin rules shared by the drag stage and the row placement menu.
/// Mirrors `PluginHostManager.resolveCollapsedSlots`: pins are honoured in every
/// collapsed mode, so "Not pinned" clears the id rather than only switching mode.
enum SettingsPinning {
    static func side(of pluginId: String, in host: PluginHostManager) -> PinSide? {
        if host.pinnedLeftPluginId == pluginId { return .left }
        if host.pinnedRightPluginId == pluginId { return .right }
        return nil
    }

    static func pinnedId(_ side: PinSide, in host: PluginHostManager) -> String? {
        let id = side == .left ? host.pinnedLeftPluginId : host.pinnedRightPluginId
        return id?.isEmpty == true ? nil : id
    }

    /// Only loaded plugin manifests can occupy a notch wing (native Music is resolved elsewhere).
    static func manifest(for pluginId: String, in host: PluginHostManager) -> PluginManifest? {
        host.manifests.first(where: { $0.id == pluginId })
    }

    static func supports(_ side: PinSide, manifest: PluginManifest) -> Bool {
        switch side {
        case .left: return manifest.collapsed?.supportsLeftSlot ?? true
        case .right: return manifest.collapsed?.supportsRightSlot ?? true
        }
    }

    static func canPin(_ pluginId: String, to side: PinSide, in host: PluginHostManager) -> Bool {
        guard let manifest = manifest(for: pluginId, in: host) else { return false }
        return supports(side, manifest: manifest)
    }

    /// Pins `pluginId` to `side`, vacating the other side if it held the same plugin, and
    /// switches the collapsed mode to `.userPinned`. Unknown / unsupported ids are ignored.
    @discardableResult
    static func pin(_ pluginId: String, to side: PinSide, in host: PluginHostManager) -> Bool {
        guard canPin(pluginId, to: side, in: host) else { return false }
        switch side {
        case .left:
            host.pinnedLeftPluginId = pluginId
            if host.pinnedRightPluginId == pluginId { host.pinnedRightPluginId = nil }
        case .right:
            host.pinnedRightPluginId = pluginId
            if host.pinnedLeftPluginId == pluginId { host.pinnedLeftPluginId = nil }
        }
        host.collapsedMode = .userPinned
        return true
    }

    /// Clears every wing holding `pluginId`. Returns false when it was not pinned.
    @discardableResult
    static func unpin(_ pluginId: String, in host: PluginHostManager) -> Bool {
        var changed = false
        if host.pinnedLeftPluginId == pluginId { host.pinnedLeftPluginId = nil; changed = true }
        if host.pinnedRightPluginId == pluginId { host.pinnedRightPluginId = nil; changed = true }
        return changed
    }

    static func modeLabel(_ mode: CollapsedSlotMode) -> String {
        switch mode {
        case .smartPriority: return "Automatic"
        case .autoCycle: return "Rotating"
        case .userPinned: return "Not pinned"
        }
    }

    /// Row placement label and whether it is the accent "Pinned …" state.
    static func placement(for pluginId: String, in host: PluginHostManager) -> (text: String, isPinned: Bool) {
        if let side = side(of: pluginId, in: host), manifest(for: pluginId, in: host) != nil {
            return ("Pinned \(side.rawValue)", true)
        }
        return (modeLabel(host.collapsedMode), false)
    }
}
