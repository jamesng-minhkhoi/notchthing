import SwiftUI

/// Native SwiftUI renderer for NotchThing's Declarative `NotchNode` tree.
public struct NotchNodeRenderer: View {
    @Environment(\.notchStyle) private var look
    public let node: NotchNode
    public let onAction: (String, String?) -> Void

    public init(node: NotchNode, onAction: @escaping (String, String?) -> Void) {
        self.node = node
        self.onAction = onAction
    }

    public var body: some View {
        switch node {
        case let .hstack(spacing, align, padding, children, motion):
            HStack(alignment: verticalAlignment(align), spacing: CGFloat(spacing ?? 8)) {
                ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                    NotchNodeRenderer(node: child, onAction: onAction)
                }
            }
            .padding(CGFloat(padding ?? 0))
            .animation(MagnetiteMotion.resolve(preset: motion), value: children.count)

        case let .vstack(spacing, align, padding, children, motion):
            VStack(alignment: horizontalAlignment(align), spacing: CGFloat(spacing ?? 6)) {
                ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                    NotchNodeRenderer(node: child, onAction: onAction)
                }
            }
            .padding(CGFloat(padding ?? 0))
            .animation(MagnetiteMotion.resolve(preset: motion), value: children.count)

        case let .grid(columns, spacing, children):
            let cols = max(1, columns)
            let gap = CGFloat(spacing ?? 8)
            let rows: [[NotchNode]] = stride(from: 0, to: children.count, by: cols).map {
                Array(children[$0..<min($0 + cols, children.count)])
            }
            VStack(alignment: .leading, spacing: gap) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    HStack(alignment: .top, spacing: gap) {
                        ForEach(Array(row.enumerated()), id: \.offset) { _, child in
                            NotchNodeRenderer(node: child, onAction: onAction)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }

        case let .scroll(axis, maxHeight, children):
            ScrollView(axis == "horizontal" ? .horizontal : .vertical, showsIndicators: false) {
                if axis == "horizontal" {
                    HStack(spacing: 8) {
                        ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                            NotchNodeRenderer(node: child, onAction: onAction)
                        }
                    }
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                            NotchNodeRenderer(node: child, onAction: onAction)
                        }
                    }
                }
            }
            .frame(maxHeight: maxHeight.map { CGFloat($0) })

        case let .spacer(minLength):
            Spacer(minLength: minLength.map { CGFloat($0) })

        case let .text(value, size, weight, color, mono, lines):
            let tint = look.color(color ?? .primary)
            if size == .hero || mono == true, value.contains(where: \.isNumber) {
                RollingDigitsText(
                    value: value,
                    font: resolvedFont(size: size, weight: weight, mono: mono ?? false),
                    color: tint,
                    lines: lines
                )
            } else {
                Text(value)
                    .font(Font(resolvedFont(size: size, weight: weight, mono: mono ?? false)))
                    .foregroundStyle(tint)
                    .lineLimit(lines)
            }

        case let .icon(sfSymbol, color, size):
            if sfSymbol.hasPrefix("brand:") {
                NotchBrandGlyph(token: sfSymbol, tint: look.color(color ?? .primary), size: CGFloat(size ?? 13))
            } else if sfSymbol.hasPrefix("status:") {
                NotchStatusGlyph(token: sfSymbol, tint: look.color(color ?? .primary))
            } else if sfSymbol.hasPrefix("tile:") {
                let dim = CGFloat(size ?? 28)
                let sym = String(sfSymbol.dropFirst(5))
                let tint = look.color(color ?? .green)
                RoundedRectangle(cornerRadius: max(6, dim * 0.28), style: .continuous)
                    .fill(tint.opacity(0.16))
                    .frame(width: dim, height: dim)
                    .overlay {
                        Image(systemName: sym)
                            .font(.system(size: max(10, dim * 0.50), weight: .medium))
                            .foregroundStyle(tint)
                    }
            } else {
                Image(systemName: sfSymbol)
                    .font(.system(size: CGFloat(size ?? 13), weight: .medium))
                    .foregroundStyle(look.color(color ?? .primary))
            }

        case let .image(src, size, radius):
            let dim = CGFloat(size ?? 36)
            AsyncImage(url: NotchImageURLValidator.safeURL(from: src)) { img in
                img.resizable().scaledToFill()
            } placeholder: {
                look.wash(0.1)
            }
            .frame(width: dim, height: dim)
            .clipShape(RoundedRectangle(cornerRadius: CGFloat(radius ?? 8), style: .continuous))

        case let .badge(label, color, pulse):
            HStack(spacing: 5) {
                if pulse == true {
                    PulsingBadgeDot(color: look.color(color ?? .green))
                } else {
                    Circle()
                        .fill(look.color(color ?? .green))
                        .frame(width: 6, height: 6)
                }
                Text(label)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(look.text(0.9))
                    .lineLimit(1)
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(look.wash(0.08), in: Capsule())

        case let .progress(value, color, _, _):
            NotchAnimatedProgressBar(value: value, color: look.gauge(color ?? .green))

        case let .ring(value, label, color, size):
            let dim = CGFloat(size ?? 64)
            let clamped = max(0, min(1, value))
            ZStack {
                Circle()
                    .stroke(look.track(0.10), style: ringStroke(diameter: dim))
                Circle()
                    .trim(from: 0, to: clamped)
                    .stroke(look.gauge(color ?? .amber), style: ringStroke(diameter: dim, cap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.35), value: clamped)
                if let label, !label.isEmpty {
                    Text(label)
                        .font(.system(size: max(11, dim * 0.21), weight: .semibold, design: .monospaced))
                        .foregroundStyle(look.isStandard ? Color.white : look.gauge(color ?? .amber))
                        .monospacedDigit()
                }
            }
            .frame(width: dim, height: dim)

        case let .ruler(value, ticks, color):
            NotchPrecisionRuler(
                value: value,
                ticks: ticks ?? 41,
                accent: look.gauge(color ?? .amber)
            )

        case let .slider(value, minVal, maxVal, actionId, color):
            let lo = minVal ?? 0
            let hi = maxVal ?? 1
            Slider(
                value: Binding(
                    get: { value },
                    set: { newVal in onAction(actionId, #"{"value":\#(newVal)}"#) }
                ),
                in: lo...max(lo + 0.01, hi)
            )
            .tint(look.gauge(color ?? .green))
            .controlSize(.mini)

        case let .toggle(label, value, actionId):
            HStack {
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(look.text(0.9))
                Spacer()
                Toggle("", isOn: Binding(
                    get: { value },
                    set: { newVal in onAction(actionId, #"{"value":\#(newVal)}"#) }
                ))
                .labelsHidden()
                .toggleStyle(.settingsSwitch)
            }

        case let .input(placeholder, value, actionId, submitActionId):
            TextField(
                placeholder,
                text: Binding(
                    get: { value },
                    set: { newText in
                        if let data = try? JSONEncoder().encode(["value": newText]),
                           let json = String(data: data, encoding: .utf8) {
                            onAction(actionId, json)
                        }
                    }
                )
            )
            .textFieldStyle(.plain)
            .font(.system(size: 12))
            .foregroundStyle(look.isStandard ? Color.white : look.ink)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(look.wash(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .onSubmit {
                if let submit = submitActionId {
                    onAction(submit, nil)
                }
            }

        case let .waveform(active, color):
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(0..<4, id: \.self) { idx in
                    Capsule()
                        .fill(look.gauge(color ?? .green))
                        .frame(width: 2.5, height: active ? CGFloat([6, 12, 9, 11][idx]) : 3)
                }
            }
            .frame(height: 12)

        case let .button(label, icon, style, actionId, payloadJSON, color, size, active, disabled, a11yLabel, a11yHint, menuItems):
            NotchNodeButtonView(
                label: label,
                icon: icon,
                style: style,
                color: color,
                size: size,
                active: active,
                disabled: disabled,
                a11yLabel: a11yLabel,
                a11yHint: a11yHint,
                menuItems: menuItems,
                onMenuAction: onAction,
                resolveColor: look.color
            ) {
                onAction(actionId, payloadJSON)
            }

        case let .dropzone(label, _):
            HStack(spacing: 6) {
                Image(systemName: "arrow.down.circle")
                    .font(.system(size: 12))
                Text(label)
                    .font(.system(size: 11.5, weight: .medium))
            }
            .foregroundStyle(look.text(0.75))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .foregroundStyle(look.wash(0.24))
            )

        case let .heatmap(cells, rows, color, cellSize, spacing, todayIndex, cellLabels):
            NotchHeatmapView(
                cells: cells,
                rows: rows ?? 7,
                color: look.isStandard ? look.color(color ?? .green) : look.ink,
                cellSize: CGFloat(cellSize ?? 10),
                spacing: CGFloat(spacing ?? 2.5),
                todayIndex: todayIndex,
                cellLabels: cellLabels
            )

        case let .pager(count, activeIndex, dotColors, actionId):
            let resolvedDots = (dotColors ?? []).map { $0.map { look.color($0) } }
            NotchPagerView(count: count, activeIndex: activeIndex, dotColors: resolvedDots) { idx in
                if let actionId {
                    onAction(actionId, #"{"index":\#(idx)}"#)
                }
            }

        case let .fileTiles(files, removeActionId, clearActionId, emptyTitle, emptySubtitle):
            NotchFileTilesView(
                files: files,
                removeActionId: removeActionId,
                clearActionId: clearActionId,
                emptyTitle: emptyTitle ?? "Drop files here",
                emptySubtitle: emptySubtitle ?? "Drag out anywhere",
                onAction: onAction
            )

        case let .mosaic(items, columns, compact, actionId, pinActionId, removeActionId, emptyTitle, emptySubtitle):
            NotchVisualMosaicView(
                items: items,
                columns: columns ?? 2,
                compact: compact ?? false,
                actionId: actionId,
                pinActionId: pinActionId,
                removeActionId: removeActionId,
                emptyTitle: emptyTitle ?? "Drop files or press ⌘C",
                emptySubtitle: emptySubtitle ?? "Screenshots, PDFs, links & colors",
                onAction: onAction
            )

        case let .deck(items, activeIndex, compact, actionId, stepActionId, pinActionId, removeActionId, emptyTitle, emptySubtitle):
            NotchVisualDeckView(
                items: items,
                activeIndex: activeIndex,
                compact: compact ?? false,
                actionId: actionId,
                stepActionId: stepActionId,
                pinActionId: pinActionId,
                removeActionId: removeActionId,
                emptyTitle: emptyTitle ?? "Drop files or press ⌘C",
                emptySubtitle: emptySubtitle ?? "Screenshots, PDFs, links & colors",
                onAction: onAction
            )

        case let .hoverRow(spacing, content, trailing, actions, tapActionId, tapPayloadJSON, detail, contextMenu):
            NotchHoverRowView(
                spacing: CGFloat(spacing ?? 10),
                content: content,
                trailing: trailing,
                actions: actions,
                tapActionId: tapActionId,
                tapPayloadJSON: tapPayloadJSON,
                detail: detail,
                contextMenu: contextMenu,
                onAction: onAction
            )
        }
    }

    /// Old displays draw a ring as separate segments.
    private func ringStroke(diameter: CGFloat, cap: CGLineCap = .butt) -> StrokeStyle {
        guard look.segmented else { return StrokeStyle(lineWidth: 4, lineCap: cap) }
        let step = .pi * diameter / 24
        return StrokeStyle(lineWidth: 4, lineCap: .butt, dash: [step * 0.42, step * 0.58])
    }

    private func verticalAlignment(_ align: String?) -> VerticalAlignment {
        switch align {
        case "leading": return .top
        case "trailing": return .bottom
        default: return .center
        }
    }

    private func horizontalAlignment(_ align: String?) -> HorizontalAlignment {
        switch align {
        case "center": return .center
        case "trailing": return .trailing
        default: return .leading
        }
    }

    private func resolvedFont(size: NotchTextSize?, weight: String?, mono: Bool) -> NSFont {
        let pt: CGFloat = switch size {
        case .xs: 11
        case .sm: 12.5
        case .md, .none: 14
        case .lg: 18
        case .xl: 26
        case .hero: 44
        }
        if size == .hero, !look.monospaced {
            let base = NSFont.monospacedDigitSystemFont(ofSize: pt, weight: .semibold)
            return base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: pt) } ?? base
        }
        let w: NSFont.Weight = switch weight {
        case "semibold": .semibold
        case "medium": .medium
        default: size == .hero ? .semibold : .regular
        }
        return mono || look.monospaced ? .monospacedSystemFont(ofSize: pt, weight: w) : .systemFont(ofSize: pt, weight: w)
    }
}

private enum NotchImageURLValidator {
    static func safeURL(from src: String) -> URL? {
        let trimmed = src.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let url = URL(string: trimmed), let scheme = url.scheme?.lowercased() {
            if scheme == "https" { return url }
            guard scheme == "file" else { return nil }
            return isAllowedLocalImagePath(url.standardizedFileURL.path) ? url : nil
        }
        guard trimmed.hasPrefix("/") else { return nil }
        let fileURL = URL(fileURLWithPath: trimmed).standardizedFileURL
        return isAllowedLocalImagePath(fileURL.path) ? fileURL : nil
    }

    private static func isAllowedLocalImagePath(_ path: String) -> Bool {
        let fm = FileManager.default
        var allowedRoots: [String] = [
            URL(fileURLWithPath: NSTemporaryDirectory()).standardizedFileURL.path,
            fm.temporaryDirectory.standardizedFileURL.path,
            Bundle.main.bundleURL.standardizedFileURL.path
        ]
        if let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            allowedRoots.append(appSupport.appendingPathComponent("NotchThing").standardizedFileURL.path)
        }
        return allowedRoots.contains { root in
            path == root || path.hasPrefix(root.hasSuffix("/") ? root : root + "/")
        }
    }
}
