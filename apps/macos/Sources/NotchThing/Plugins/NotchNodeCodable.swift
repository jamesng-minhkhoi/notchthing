import Foundation

public struct FileTileItem: Codable, Equatable, Sendable {
    public let name: String
    public let path: String

    public init(name: String, path: String) {
        self.name = name
        self.path = path
    }
}

extension NotchNode {
    private enum CodingKeys: String, CodingKey {
        case type, spacing, align, padding, children, minLength, columns, axis, maxHeight, motion
        case value, size, weight, color, mono, lines, min, max, placeholder, submitActionId
        case sfSymbol, src, radius, label, pulse, interactive, actionId, ticks
        case active, disabled, a11yLabel, a11yHint, icon, style, payload, accepts
        case cells, cellLabels, rows, cellSize, todayIndex
        case files, removeActionId, clearActionId, emptyTitle, emptySubtitle
        case count, activeIndex, dotColors
        case items, compact, pinActionId, stepActionId
        case content, trailing, actions, tapActionId, tapPayload, detail, menuItems, contextMenu
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let type = try c.decode(String.self, forKey: .type)
        switch type {
        case "hstack":
            self = .hstack(
                spacing: try c.decodeIfPresent(Double.self, forKey: .spacing),
                align: try c.decodeIfPresent(String.self, forKey: .align),
                padding: try c.decodeIfPresent(Double.self, forKey: .padding),
                children: try c.decodeIfPresent([NotchNode].self, forKey: .children) ?? [],
                motion: try c.decodeIfPresent(String.self, forKey: .motion)
            )
        case "vstack":
            self = .vstack(
                spacing: try c.decodeIfPresent(Double.self, forKey: .spacing),
                align: try c.decodeIfPresent(String.self, forKey: .align),
                padding: try c.decodeIfPresent(Double.self, forKey: .padding),
                children: try c.decodeIfPresent([NotchNode].self, forKey: .children) ?? [],
                motion: try c.decodeIfPresent(String.self, forKey: .motion)
            )
        case "grid":
            self = .grid(
                columns: try c.decodeIfPresent(Int.self, forKey: .columns) ?? 2,
                spacing: try c.decodeIfPresent(Double.self, forKey: .spacing),
                children: try c.decodeIfPresent([NotchNode].self, forKey: .children) ?? []
            )
        case "scroll":
            self = .scroll(
                axis: try c.decodeIfPresent(String.self, forKey: .axis),
                maxHeight: try c.decodeIfPresent(Double.self, forKey: .maxHeight),
                children: try c.decodeIfPresent([NotchNode].self, forKey: .children) ?? []
            )
        case "spacer":
            self = .spacer(minLength: try c.decodeIfPresent(Double.self, forKey: .minLength))
        case "text":
            self = .text(
                value: try c.decode(String.self, forKey: .value),
                size: try c.decodeIfPresent(NotchTextSize.self, forKey: .size),
                weight: try c.decodeIfPresent(String.self, forKey: .weight),
                color: try c.decodeIfPresent(NotchColorToken.self, forKey: .color),
                mono: try c.decodeIfPresent(Bool.self, forKey: .mono),
                lines: try c.decodeIfPresent(Int.self, forKey: .lines)
            )
        case "icon":
            self = .icon(
                sfSymbol: try c.decode(String.self, forKey: .sfSymbol),
                color: try c.decodeIfPresent(NotchColorToken.self, forKey: .color),
                size: try c.decodeIfPresent(Double.self, forKey: .size)
            )
        case "image":
            self = .image(
                src: try c.decode(String.self, forKey: .src),
                size: try c.decodeIfPresent(Double.self, forKey: .size),
                radius: try c.decodeIfPresent(Double.self, forKey: .radius)
            )
        case "badge":
            self = .badge(
                label: try c.decode(String.self, forKey: .label),
                color: try c.decodeIfPresent(NotchColorToken.self, forKey: .color),
                pulse: try c.decodeIfPresent(Bool.self, forKey: .pulse)
            )
        case "progress":
            self = .progress(
                value: try c.decode(Double.self, forKey: .value),
                color: try c.decodeIfPresent(NotchColorToken.self, forKey: .color),
                interactive: try c.decodeIfPresent(Bool.self, forKey: .interactive),
                actionId: try c.decodeIfPresent(String.self, forKey: .actionId)
            )
        case "ring":
            self = .ring(
                value: try c.decode(Double.self, forKey: .value),
                label: try c.decodeIfPresent(String.self, forKey: .label),
                color: try c.decodeIfPresent(NotchColorToken.self, forKey: .color),
                size: try c.decodeIfPresent(Double.self, forKey: .size)
            )
        case "ruler":
            self = .ruler(
                value: try c.decode(Double.self, forKey: .value),
                ticks: try c.decodeIfPresent(Int.self, forKey: .ticks),
                color: try c.decodeIfPresent(NotchColorToken.self, forKey: .color)
            )
        case "slider":
            self = .slider(
                value: try c.decode(Double.self, forKey: .value),
                min: try c.decodeIfPresent(Double.self, forKey: .min),
                max: try c.decodeIfPresent(Double.self, forKey: .max),
                actionId: try c.decode(String.self, forKey: .actionId),
                color: try c.decodeIfPresent(NotchColorToken.self, forKey: .color)
            )
        case "toggle":
            self = .toggle(
                label: try c.decode(String.self, forKey: .label),
                value: try c.decode(Bool.self, forKey: .value),
                actionId: try c.decode(String.self, forKey: .actionId)
            )
        case "input":
            self = .input(
                placeholder: try c.decodeIfPresent(String.self, forKey: .placeholder) ?? "",
                value: try c.decodeIfPresent(String.self, forKey: .value) ?? "",
                actionId: try c.decode(String.self, forKey: .actionId),
                submitActionId: try c.decodeIfPresent(String.self, forKey: .submitActionId)
            )
        case "waveform":
            self = .waveform(
                active: try c.decodeIfPresent(Bool.self, forKey: .active) ?? true,
                color: try c.decodeIfPresent(NotchColorToken.self, forKey: .color)
            )
        case "button":
            self = try Self.decodeButton(from: c)
        case "dropzone":
            self = .dropzone(
                label: try c.decode(String.self, forKey: .label),
                accepts: try c.decodeIfPresent([DropType].self, forKey: .accepts) ?? []
            )
        case "heatmap":
            self = .heatmap(
                cells: try c.decode([Int].self, forKey: .cells),
                rows: try c.decodeIfPresent(Int.self, forKey: .rows),
                color: try c.decodeIfPresent(NotchColorToken.self, forKey: .color),
                cellSize: try c.decodeIfPresent(Double.self, forKey: .cellSize),
                spacing: try c.decodeIfPresent(Double.self, forKey: .spacing),
                todayIndex: try c.decodeIfPresent(Int.self, forKey: .todayIndex),
                cellLabels: try c.decodeIfPresent([String].self, forKey: .cellLabels)
            )
        case "pager":
            self = .pager(
                count: try c.decode(Int.self, forKey: .count),
                activeIndex: try c.decode(Int.self, forKey: .activeIndex),
                dotColors: try c.decodeIfPresent([NotchColorToken?].self, forKey: .dotColors),
                actionId: try c.decodeIfPresent(String.self, forKey: .actionId)
            )
        case "file_tiles":
            self = .fileTiles(
                files: try c.decodeIfPresent([FileTileItem].self, forKey: .files) ?? [],
                removeActionId: try c.decodeIfPresent(String.self, forKey: .removeActionId),
                clearActionId: try c.decodeIfPresent(String.self, forKey: .clearActionId),
                emptyTitle: try c.decodeIfPresent(String.self, forKey: .emptyTitle),
                emptySubtitle: try c.decodeIfPresent(String.self, forKey: .emptySubtitle)
            )
        case "mosaic":
            self = .mosaic(
                items: try c.decodeIfPresent([VisualItem].self, forKey: .items) ?? [],
                columns: try c.decodeIfPresent(Int.self, forKey: .columns),
                compact: try c.decodeIfPresent(Bool.self, forKey: .compact),
                actionId: try c.decodeIfPresent(String.self, forKey: .actionId),
                pinActionId: try c.decodeIfPresent(String.self, forKey: .pinActionId),
                removeActionId: try c.decodeIfPresent(String.self, forKey: .removeActionId),
                emptyTitle: try c.decodeIfPresent(String.self, forKey: .emptyTitle),
                emptySubtitle: try c.decodeIfPresent(String.self, forKey: .emptySubtitle)
            )
        case "deck":
            self = .deck(
                items: try c.decodeIfPresent([VisualItem].self, forKey: .items) ?? [],
                activeIndex: try c.decodeIfPresent(Int.self, forKey: .activeIndex) ?? 0,
                compact: try c.decodeIfPresent(Bool.self, forKey: .compact),
                actionId: try c.decodeIfPresent(String.self, forKey: .actionId),
                stepActionId: try c.decodeIfPresent(String.self, forKey: .stepActionId),
                pinActionId: try c.decodeIfPresent(String.self, forKey: .pinActionId),
                removeActionId: try c.decodeIfPresent(String.self, forKey: .removeActionId),
                emptyTitle: try c.decodeIfPresent(String.self, forKey: .emptyTitle),
                emptySubtitle: try c.decodeIfPresent(String.self, forKey: .emptySubtitle)
            )
        case "hover_row":
            let tapPayloadJSON = try Self.decodePayloadJSON(from: c, forKey: .tapPayload)
            self = .hoverRow(
                spacing: try c.decodeIfPresent(Double.self, forKey: .spacing),
                content: try c.decodeIfPresent([NotchNode].self, forKey: .content) ?? [],
                trailing: try c.decodeIfPresent(NotchNode.self, forKey: .trailing),
                actions: try c.decodeIfPresent([NotchNode].self, forKey: .actions) ?? [],
                tapActionId: try c.decodeIfPresent(String.self, forKey: .tapActionId),
                tapPayloadJSON: tapPayloadJSON,
                detail: try c.decodeIfPresent(NotchNode.self, forKey: .detail),
                contextMenu: try c.decodeIfPresent([NotchMenuItem].self, forKey: .contextMenu)
            )
        default:
            self = .text(value: "", size: .xs, weight: nil, color: .muted, mono: nil, lines: 1)
        }
    }

    private static func decodePayloadJSON(from c: KeyedDecodingContainer<CodingKeys>, forKey key: CodingKeys) throws -> String? {
        guard let rawPayload = try c.decodeIfPresent([String: AnyCodableValue].self, forKey: key),
              let data = try? JSONEncoder().encode(rawPayload) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func decodeButton(from c: KeyedDecodingContainer<CodingKeys>) throws -> NotchNode {
        let payloadJSON = try decodePayloadJSON(from: c, forKey: .payload)
        return .button(
            label: try c.decodeIfPresent(String.self, forKey: .label) ?? "",
            icon: try c.decodeIfPresent(String.self, forKey: .icon),
            style: try c.decodeIfPresent(String.self, forKey: .style),
            actionId: try c.decodeIfPresent(String.self, forKey: .actionId) ?? "",
            payloadJSON: payloadJSON,
            color: try c.decodeIfPresent(NotchColorToken.self, forKey: .color),
            size: try c.decodeIfPresent(NotchTextSize.self, forKey: .size),
            active: try c.decodeIfPresent(Bool.self, forKey: .active),
            disabled: try c.decodeIfPresent(Bool.self, forKey: .disabled),
            a11yLabel: try c.decodeIfPresent(String.self, forKey: .a11yLabel),
            a11yHint: try c.decodeIfPresent(String.self, forKey: .a11yHint),
            menuItems: try c.decodeIfPresent([NotchMenuItem].self, forKey: .menuItems)
        )
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case let .hstack(spacing, align, padding, children, motion):
            try c.encode("hstack", forKey: .type)
            try c.encodeIfPresent(spacing, forKey: .spacing)
            try c.encodeIfPresent(align, forKey: .align)
            try c.encodeIfPresent(padding, forKey: .padding)
            try c.encode(children, forKey: .children)
            try c.encodeIfPresent(motion, forKey: .motion)
        case let .vstack(spacing, align, padding, children, motion):
            try c.encode("vstack", forKey: .type)
            try c.encodeIfPresent(spacing, forKey: .spacing)
            try c.encodeIfPresent(align, forKey: .align)
            try c.encodeIfPresent(padding, forKey: .padding)
            try c.encode(children, forKey: .children)
            try c.encodeIfPresent(motion, forKey: .motion)
        case let .grid(columns, spacing, children):
            try c.encode("grid", forKey: .type)
            try c.encode(columns, forKey: .columns)
            try c.encodeIfPresent(spacing, forKey: .spacing)
            try c.encode(children, forKey: .children)
        case let .scroll(axis, maxHeight, children):
            try c.encode("scroll", forKey: .type)
            try c.encodeIfPresent(axis, forKey: .axis)
            try c.encodeIfPresent(maxHeight, forKey: .maxHeight)
            try c.encode(children, forKey: .children)
        case let .spacer(minLength):
            try c.encode("spacer", forKey: .type)
            try c.encodeIfPresent(minLength, forKey: .minLength)
        case let .text(value, size, weight, color, mono, lines):
            try c.encode("text", forKey: .type)
            try c.encode(value, forKey: .value)
            try c.encodeIfPresent(size, forKey: .size)
            try c.encodeIfPresent(weight, forKey: .weight)
            try c.encodeIfPresent(color, forKey: .color)
            try c.encodeIfPresent(mono, forKey: .mono)
            try c.encodeIfPresent(lines, forKey: .lines)
        case let .icon(sfSymbol, color, size):
            try c.encode("icon", forKey: .type)
            try c.encode(sfSymbol, forKey: .sfSymbol)
            try c.encodeIfPresent(color, forKey: .color)
            try c.encodeIfPresent(size, forKey: .size)
        case let .image(src, size, radius):
            try c.encode("image", forKey: .type)
            try c.encode(src, forKey: .src)
            try c.encodeIfPresent(size, forKey: .size)
            try c.encodeIfPresent(radius, forKey: .radius)
        case let .badge(label, color, pulse):
            try c.encode("badge", forKey: .type)
            try c.encode(label, forKey: .label)
            try c.encodeIfPresent(color, forKey: .color)
            try c.encodeIfPresent(pulse, forKey: .pulse)
        case let .progress(value, color, interactive, actionId):
            try c.encode("progress", forKey: .type)
            try c.encode(value, forKey: .value)
            try c.encodeIfPresent(color, forKey: .color)
            try c.encodeIfPresent(interactive, forKey: .interactive)
            try c.encodeIfPresent(actionId, forKey: .actionId)
        case let .ring(value, label, color, size):
            try c.encode("ring", forKey: .type)
            try c.encode(value, forKey: .value)
            try c.encodeIfPresent(label, forKey: .label)
            try c.encodeIfPresent(color, forKey: .color)
            try c.encodeIfPresent(size, forKey: .size)
        case let .ruler(value, ticks, color):
            try c.encode("ruler", forKey: .type)
            try c.encode(value, forKey: .value)
            try c.encodeIfPresent(ticks, forKey: .ticks)
            try c.encodeIfPresent(color, forKey: .color)
        case let .slider(value, min, max, actionId, color):
            try c.encode("slider", forKey: .type)
            try c.encode(value, forKey: .value)
            try c.encodeIfPresent(min, forKey: .min)
            try c.encodeIfPresent(max, forKey: .max)
            try c.encode(actionId, forKey: .actionId)
            try c.encodeIfPresent(color, forKey: .color)
        case let .toggle(label, value, actionId):
            try c.encode("toggle", forKey: .type)
            try c.encode(label, forKey: .label)
            try c.encode(value, forKey: .value)
            try c.encode(actionId, forKey: .actionId)
        case let .input(placeholder, value, actionId, submitActionId):
            try c.encode("input", forKey: .type)
            try c.encode(placeholder, forKey: .placeholder)
            try c.encode(value, forKey: .value)
            try c.encode(actionId, forKey: .actionId)
            try c.encodeIfPresent(submitActionId, forKey: .submitActionId)
        case let .waveform(active, color):
            try c.encode("waveform", forKey: .type)
            try c.encode(active, forKey: .active)
            try c.encodeIfPresent(color, forKey: .color)
        case let .button(label, icon, style, actionId, _, color, size, active, disabled, a11yLabel, a11yHint, menuItems):
            try c.encode("button", forKey: .type)
            try c.encode(label, forKey: .label)
            try c.encodeIfPresent(icon, forKey: .icon)
            try c.encodeIfPresent(style, forKey: .style)
            try c.encode(actionId, forKey: .actionId)
            try c.encodeIfPresent(color, forKey: .color)
            try c.encodeIfPresent(size, forKey: .size)
            try c.encodeIfPresent(active, forKey: .active)
            try c.encodeIfPresent(disabled, forKey: .disabled)
            try c.encodeIfPresent(a11yLabel, forKey: .a11yLabel)
            try c.encodeIfPresent(a11yHint, forKey: .a11yHint)
            try c.encodeIfPresent(menuItems, forKey: .menuItems)
        case let .dropzone(label, accepts):
            try c.encode("dropzone", forKey: .type)
            try c.encode(label, forKey: .label)
            try c.encode(accepts, forKey: .accepts)
        case let .heatmap(cells, rows, color, cellSize, spacing, todayIndex, cellLabels):
            try c.encode("heatmap", forKey: .type)
            try c.encode(cells, forKey: .cells)
            try c.encodeIfPresent(rows, forKey: .rows)
            try c.encodeIfPresent(color, forKey: .color)
            try c.encodeIfPresent(cellSize, forKey: .cellSize)
            try c.encodeIfPresent(spacing, forKey: .spacing)
            try c.encodeIfPresent(todayIndex, forKey: .todayIndex)
            try c.encodeIfPresent(cellLabels, forKey: .cellLabels)
        case let .pager(count, activeIndex, dotColors, actionId):
            try c.encode("pager", forKey: .type)
            try c.encode(count, forKey: .count)
            try c.encode(activeIndex, forKey: .activeIndex)
            try c.encodeIfPresent(dotColors, forKey: .dotColors)
            try c.encodeIfPresent(actionId, forKey: .actionId)
        case let .fileTiles(files, removeActionId, clearActionId, emptyTitle, emptySubtitle):
            try c.encode("file_tiles", forKey: .type)
            try c.encode(files, forKey: .files)
            try c.encodeIfPresent(removeActionId, forKey: .removeActionId)
            try c.encodeIfPresent(clearActionId, forKey: .clearActionId)
            try c.encodeIfPresent(emptyTitle, forKey: .emptyTitle)
            try c.encodeIfPresent(emptySubtitle, forKey: .emptySubtitle)
        case let .mosaic(items, columns, compact, actionId, pinActionId, removeActionId, emptyTitle, emptySubtitle):
            try c.encode("mosaic", forKey: .type)
            try c.encode(items, forKey: .items)
            try c.encodeIfPresent(columns, forKey: .columns)
            try c.encodeIfPresent(compact, forKey: .compact)
            try c.encodeIfPresent(actionId, forKey: .actionId)
            try c.encodeIfPresent(pinActionId, forKey: .pinActionId)
            try c.encodeIfPresent(removeActionId, forKey: .removeActionId)
            try c.encodeIfPresent(emptyTitle, forKey: .emptyTitle)
            try c.encodeIfPresent(emptySubtitle, forKey: .emptySubtitle)
        case let .deck(items, activeIndex, compact, actionId, stepActionId, pinActionId, removeActionId, emptyTitle, emptySubtitle):
            try c.encode("deck", forKey: .type)
            try c.encode(items, forKey: .items)
            try c.encode(activeIndex, forKey: .activeIndex)
            try c.encodeIfPresent(compact, forKey: .compact)
            try c.encodeIfPresent(actionId, forKey: .actionId)
            try c.encodeIfPresent(stepActionId, forKey: .stepActionId)
            try c.encodeIfPresent(pinActionId, forKey: .pinActionId)
            try c.encodeIfPresent(removeActionId, forKey: .removeActionId)
            try c.encodeIfPresent(emptyTitle, forKey: .emptyTitle)
            try c.encodeIfPresent(emptySubtitle, forKey: .emptySubtitle)
        case let .hoverRow(spacing, content, trailing, actions, tapActionId, tapPayloadJSON, detail, contextMenu):
            try c.encode("hover_row", forKey: .type)
            try c.encodeIfPresent(spacing, forKey: .spacing)
            try c.encode(content, forKey: .content)
            try c.encodeIfPresent(trailing, forKey: .trailing)
            try c.encode(actions, forKey: .actions)
            try c.encodeIfPresent(tapActionId, forKey: .tapActionId)
            try c.encodeIfPresent(detail, forKey: .detail)
            try c.encodeIfPresent(contextMenu, forKey: .contextMenu)
            if let tapPayloadJSON,
               let data = tapPayloadJSON.data(using: .utf8),
               let decoded = try? JSONDecoder().decode([String: AnyCodableValue].self, from: data) {
                try c.encode(decoded, forKey: .tapPayload)
            }
        }
    }
}

extension NotchMenuItem {
    private enum MenuKeys: String, CodingKey {
        case label, icon, destructive, actionId, payload
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: MenuKeys.self)
        label = try c.decode(String.self, forKey: .label)
        icon = try c.decodeIfPresent(String.self, forKey: .icon)
        destructive = try c.decodeIfPresent(Bool.self, forKey: .destructive)
        actionId = try c.decode(String.self, forKey: .actionId)
        if let rawPayload = try c.decodeIfPresent([String: AnyCodableValue].self, forKey: .payload),
           let data = try? JSONEncoder().encode(rawPayload) {
            payloadJSON = String(data: data, encoding: .utf8)
        } else {
            payloadJSON = nil
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: MenuKeys.self)
        try c.encode(label, forKey: .label)
        try c.encodeIfPresent(icon, forKey: .icon)
        try c.encodeIfPresent(destructive, forKey: .destructive)
        try c.encode(actionId, forKey: .actionId)
        if let payloadJSON,
           let data = payloadJSON.data(using: .utf8),
           let decoded = try? JSONDecoder().decode([String: AnyCodableValue].self, from: data) {
            try c.encode(decoded, forKey: .payload)
        }
    }
}
