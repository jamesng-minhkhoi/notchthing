import Foundation

public enum PluginPermission: String, Codable, CaseIterable, Hashable, Sendable {
    case network
    case notifications
    case files
    case clipboard
    case calendar
    case notes
    case mcp
    case processes
    case telemetry

    public var displayTitle: String {
        switch self {
        case .network: return "Network Requests"
        case .notifications: return "macOS Notifications"
        case .files: return "Sandboxed File Stash"
        case .clipboard: return "Clipboard Access"
        case .calendar: return "Calendar Events"
        case .notes: return "Apple Notes"
        case .mcp: return "Local MCP Bridge"
        case .processes: return "Running Processes"
        case .telemetry: return "System Telemetry"
        }
    }
}

public enum DropType: String, Codable, Hashable, Sendable {
    case url = "drop:url"
    case audio = "drop:audio"
    case file = "drop:file"
    case image = "drop:image"
    case text = "drop:text"
}

public enum NotchColorToken: String, Codable, Hashable, Sendable {
    case primary, secondary, muted, green, amber, blue, purple, red
}

public enum NotchTextSize: String, Codable, Hashable, Sendable {
    case xs, sm, md, lg, xl, hero
}

public struct PluginCollapsedConfig: Codable, Hashable, Sendable {
    public let supportsLeftSlot: Bool?
    public let supportsRightSlot: Bool?
    public let defaultPriority: Int?
}

public struct PluginMCPToolSpec: Codable, Hashable, Sendable {
    public let name: String
    public let description: String
}

public struct PluginPreferenceSpec: Codable, Identifiable, Hashable, Sendable {
    public var id: String { key }
    public let key: String
    public let title: String
    public let description: String?
    public let type: String
    public let defaultValue: AnyCodableValue?
    public let options: [String]?
    public let optionLabels: [String: String]?

    public init(
        key: String,
        title: String,
        description: String?,
        type: String,
        defaultValue: AnyCodableValue?,
        options: [String]?,
        optionLabels: [String: String]? = nil
    ) {
        self.key = key
        self.title = title
        self.description = description
        self.type = type
        self.defaultValue = defaultValue
        self.options = options
        self.optionLabels = optionLabels
    }
}

public struct PluginCommandSpec: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let defaultShortcut: String?
}

public struct PluginManifest: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let shortName: String
    public let icon: String
    public let version: String
    public let minHostVersion: String
    public let author: String
    public let repository: String
    public let description: String
    public let entry: String
    public let permissions: [PluginPermission]
    public let allowedDomains: [String]?
    public let processMatch: [String]?
    public let dropTypes: [DropType]?
    public let preferences: [PluginPreferenceSpec]?
    public let commands: [PluginCommandSpec]?
    public let collapsed: PluginCollapsedConfig?
    public let mcpTools: [PluginMCPToolSpec]?
}

/// Liskov Substitution contract implemented by both sandboxed JS plugins and native Swift plugins.
public protocol NotchPlugin: AnyObject {
    var manifest: PluginManifest { get }
    var isFaulted: Bool { get }
    var lastError: String? { get }
    /// Why the last card / expanded render threw; nil when it succeeded or was empty on purpose.
    var cardError: String? { get }
    var expandedError: String? { get }
    func renderCollapsed() -> CollapsedRender?
    func renderExpanded() -> NotchNode?
    func renderCard() -> NotchNode?
    @discardableResult func dispatchTick() -> Bool
    func dispatchAction(actionId: String, payloadJSON: String?)
    func dispatchDrop(_ payload: PluginDropPayload)
    func dispatchMCP(toolName: String, argsJSON: String) -> String
    @discardableResult func dispatchEvent(name: String, payloadJSON: String) -> Bool
    @discardableResult func dispatchKey(_ key: String) -> Bool
    func dispatchLifecycle(_ hook: String)
    func resetFault()
    func teardown()
}

public extension NotchPlugin {
    var cardError: String? { nil }
    var expandedError: String? { nil }
    func renderCard() -> NotchNode? { renderExpanded() }
    func dispatchKey(_ key: String) -> Bool { false }
}

public struct PluginDropPayload: Codable, Hashable, Sendable {
    public let kind: DropType
    public let value: String
    public let fileName: String?

    public init(kind: DropType, value: String, fileName: String? = nil) {
        self.kind = kind
        self.value = value
        self.fileName = fileName
    }
}

public struct PluginNotificationEvent: Equatable, Sendable {
    public let pluginId: String
    public let title: String
    public let body: String
}

public struct CollapsedRender: Codable, Equatable, Sendable {
    public let left: NotchNode?
    public let right: NotchNode?
    public let priority: Int?
    public let accentColor: NotchColorToken?
    /// True while something is going on that shouldn't be covered by the music bars.
    public let live: Bool?
    /// One short line for the small Overview grid, such as the latest note.
    public let summary: String?

    public init(
        left: NotchNode?, right: NotchNode?, priority: Int?, accentColor: NotchColorToken? = nil,
        live: Bool? = nil, summary: String? = nil
    ) {
        self.left = left
        self.right = right
        self.priority = priority
        self.accentColor = accentColor
        self.live = live
        self.summary = summary
    }
}

public enum CollapsedSlotMode: String, Codable, CaseIterable, Sendable {
    case smartPriority = "priority"
    case userPinned = "pinned"
    case autoCycle = "carousel"
}

public struct NotchMenuItem: Codable, Equatable, Sendable {
    public let label: String
    public let icon: String?
    public let destructive: Bool?
    public let actionId: String
    public let payloadJSON: String?

    public init(
        label: String,
        icon: String? = nil,
        destructive: Bool? = nil,
        actionId: String,
        payloadJSON: String? = nil
    ) {
        self.label = label
        self.icon = icon
        self.destructive = destructive
        self.actionId = actionId
        self.payloadJSON = payloadJSON
    }
}

public indirect enum NotchNode: Codable, Equatable, Sendable {
    case hstack(spacing: Double?, align: String?, padding: Double?, children: [NotchNode], motion: String? = nil)
    case vstack(spacing: Double?, align: String?, padding: Double?, children: [NotchNode], motion: String? = nil)
    case grid(columns: Int, spacing: Double?, children: [NotchNode])
    case scroll(axis: String?, maxHeight: Double?, children: [NotchNode])
    case spacer(minLength: Double?)
    case text(
        value: String,
        size: NotchTextSize?,
        weight: String?,
        color: NotchColorToken?,
        mono: Bool?,
        lines: Int?
    )
    case icon(sfSymbol: String, color: NotchColorToken?, size: Double?)
    case image(src: String, size: Double?, radius: Double?)
    case badge(label: String, color: NotchColorToken?, pulse: Bool?)
    case progress(value: Double, color: NotchColorToken?, interactive: Bool?, actionId: String?)
    case ring(value: Double, label: String?, color: NotchColorToken?, size: Double?)
    case ruler(value: Double, ticks: Int?, color: NotchColorToken?)
    case slider(value: Double, min: Double?, max: Double?, actionId: String, color: NotchColorToken?)
    case toggle(label: String, value: Bool, actionId: String)
    case input(placeholder: String, value: String, actionId: String, submitActionId: String?)
    case waveform(active: Bool, color: NotchColorToken?)
    case button(
        label: String,
        icon: String?,
        style: String?,
        actionId: String,
        payloadJSON: String?,
        color: NotchColorToken?,
        size: NotchTextSize?,
        active: Bool?,
        disabled: Bool?,
        a11yLabel: String?,
        a11yHint: String?,
        menuItems: [NotchMenuItem]? = nil
    )
    case dropzone(label: String, accepts: [DropType])
    case heatmap(
        cells: [Int],
        rows: Int?,
        color: NotchColorToken?,
        cellSize: Double?,
        spacing: Double?,
        todayIndex: Int?,
        cellLabels: [String]?
    )
    case pager(count: Int, activeIndex: Int, dotColors: [NotchColorToken?]?, actionId: String?)
    case fileTiles(
        files: [FileTileItem],
        removeActionId: String?,
        clearActionId: String?,
        emptyTitle: String?,
        emptySubtitle: String?
    )
    case mosaic(
        items: [VisualItem],
        columns: Int?,
        compact: Bool?,
        actionId: String?,
        pinActionId: String?,
        removeActionId: String?,
        emptyTitle: String?,
        emptySubtitle: String?
    )
    case deck(
        items: [VisualItem],
        activeIndex: Int,
        compact: Bool?,
        actionId: String?,
        stepActionId: String?,
        pinActionId: String?,
        removeActionId: String?,
        emptyTitle: String?,
        emptySubtitle: String?
    )
    case hoverRow(
        spacing: Double?,
        content: [NotchNode],
        trailing: NotchNode?,
        actions: [NotchNode],
        tapActionId: String? = nil,
        tapPayloadJSON: String? = nil,
        detail: NotchNode? = nil,
        contextMenu: [NotchMenuItem]? = nil
    )
}
