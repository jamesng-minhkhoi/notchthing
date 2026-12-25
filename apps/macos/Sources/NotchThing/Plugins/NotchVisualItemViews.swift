import AppKit
import SwiftUI

public struct VisualItem: Codable, Equatable, Sendable {
    public let id: String
    public let kind: String
    public let title: String
    public let subtitle: String?
    public let path: String?
    public let pinned: Bool?
    public let copied: Bool?
    public let selected: Bool?

    public init(
        id: String,
        kind: String,
        title: String,
        subtitle: String? = nil,
        path: String? = nil,
        pinned: Bool? = nil,
        copied: Bool? = nil,
        selected: Bool? = nil
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.path = path
        self.pinned = pinned
        self.copied = copied
        self.selected = selected
    }
}

/// Renders a single visual-first tile (image/PDF thumbnail, color swatch, URL domain card, or code/text snippet).
struct VisualItemTileBody: View {
    @Environment(\.notchStyle) private var look
    let item: VisualItem
    let compact: Bool

    var body: some View {
        ZStack {
            content
            if item.copied == true {
                Color(red: 12 / 255, green: 12 / 255, blue: 14 / 255).opacity(0.86)
                Label("Copied", systemImage: "checkmark")
                    .font(.system(size: compact ? 10 : 11.5, weight: .semibold))
                    .foregroundStyle(MagnetiteColor.equalizerGreen) // on its own dark cover
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if item.kind == "color", let swatch = Color.hexSwatch(item.title) {
            swatch.color
                .overlay {
                    Text(item.title.uppercased())
                        .font(.system(size: compact ? 9.5 : 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(swatch.isLight ? Color(red: 5 / 255, green: 6 / 255, blue: 8 / 255) : Color.white)
                }
        } else if let path = item.path, !path.isEmpty,
                  item.kind == "image" || item.kind == "pdf" || item.kind == "file" {
            let url = URL(fileURLWithPath: path)
            ZStack(alignment: .bottomLeading) {
                Color.clear
                    .overlay {
                        NotchAsyncFileThumbnail(url: url)
                    }
                    .clipped()
                LinearGradient(
                    colors: [.clear, Color.black.opacity(0.82)],
                    startPoint: .center,
                    endPoint: .bottom
                )
                Text(item.title)
                    .font(.system(size: compact ? 8.5 : 10, weight: .medium))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .padding(.horizontal, compact ? 5 : 8)
                    .padding(.bottom, compact ? 3 : 5)
            }
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
            .clipped()
        } else if item.kind == "url" {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Image(systemName: "link")
                        .font(.system(size: compact ? 8.5 : 10, weight: .semibold))
                        .foregroundStyle(look.isStandard ? Color(red: 90 / 255, green: 200 / 255, blue: 250 / 255) : look.color(.blue))
                    Text(item.subtitle ?? "Link")
                        .font(.system(size: compact ? 9 : 10.5, weight: .semibold))
                        .foregroundStyle(look.ink)
                        .lineLimit(1)
                }
                Text(item.title)
                    .font(.system(size: compact ? 8.5 : 10))
                    .foregroundStyle(look.sub)
                    .lineLimit(compact ? 2 : 3)
                Spacer(minLength: 0)
            }
            .padding(compact ? 6 : 9)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(look.wash(0.05))
        } else {
            Text(item.title)
                .font(
                    item.kind == "code"
                        ? .system(size: compact ? 9 : 10.5, design: .monospaced)
                        : .system(size: compact ? 9.5 : 11)
                )
                .foregroundStyle(look.ink)
                .lineLimit(compact ? 3 : 4)
                .padding(compact ? 6 : 9)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(look.wash(0.045))
        }
    }
}

/// V1: 2×2 Visual Mosaic (Overview & Expanded).
struct NotchVisualMosaicView: View {
    @Environment(\.notchStyle) private var look
    let items: [VisualItem]
    let columns: Int
    let compact: Bool
    let actionId: String?
    let pinActionId: String?
    let removeActionId: String?
    let emptyTitle: String
    let emptySubtitle: String
    let onAction: (String, String?) -> Void

    @State private var hoveredID: String?

    var body: some View {
        if items.isEmpty {
            VisualEmptyWell(title: emptyTitle, subtitle: emptySubtitle, compact: compact)
        } else {
            let cols = max(1, columns)
            let gap: CGFloat = compact ? 6 : 9
            let visible = compact ? Array(items.prefix(4)) : items
            let rows: [[(Int, VisualItem)]] = stride(from: 0, to: visible.count, by: cols).map { start in
                (start..<min(start + cols, visible.count)).map { ($0, visible[$0]) }
            }
            VStack(spacing: gap) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    HStack(spacing: gap) {
                        ForEach(row, id: \.1.id) { idx, item in
                            tileCard(item: item, index: idx)
                                .preference(key: SelectedTileKey.self, value: !compact && item.selected == true ? item.id : nil)
                                .id(item.id)
                        }
                        if row.count < cols {
                            ForEach(0..<(cols - row.count), id: \.self) { _ in
                                Color.clear.frame(maxWidth: .infinity, maxHeight: 0)
                            }
                        }
                    }
                }
            }
        }
    }

    private func tileCard(item: VisualItem, index: Int) -> some View {
        let isHovered = hoveredID == item.id
        let radius: CGFloat = compact ? 9 : 12
        let reduceMotion = MagnetiteMotion.reduceMotion
        return ZStack(alignment: .topTrailing) {
            VisualItemTileBody(item: item, compact: compact)
                .frame(minWidth: 0, maxWidth: .infinity)
                .frame(height: compact ? 54 : (columns > 2 ? 62 : 78))
                .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .strokeBorder(look.wash(isHovered ? 0.28 : 0.12), lineWidth: 0.6)
                )
                .overlay { if item.selected == true { selectionRing(radius: radius) } }
                .overlay(alignment: .topLeading) {
                    if item.pinned == true && !isHovered {
                        Image(systemName: "pin.fill")
                            .font(.system(size: compact ? 7 : 8, weight: .bold))
                            .foregroundStyle(MagnetiteColor.warning)
                            .padding(3)
                            .background(Color.black.opacity(0.72), in: Circle())
                            .padding(4)
                            .accessibilityLabel("Pinned")
                    }
                }

            if !compact && (pinActionId != nil || removeActionId != nil) {
                HStack(spacing: 3) {
                    if let pinActionId {
                        miniCircleBtn(
                            icon: item.pinned == true ? "pin.fill" : "pin",
                            label: item.pinned == true ? "Unpin \(item.title)" : "Pin \(item.title)",
                            tint: item.pinned == true ? MagnetiteColor.warning : .white
                        ) { onAction(pinActionId, #"{"index":\#(index)}"#) }
                    }
                    if let removeActionId {
                        miniCircleBtn(icon: "xmark", label: "Remove \(item.title)", tint: .white) {
                            onAction(removeActionId, #"{"index":\#(index)}"#)
                        }
                    }
                }
                .padding(3)
                .background(
                    Capsule()
                        .fill(Color(red: 10 / 255, green: 10 / 255, blue: 14 / 255).opacity(0.82))
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 0.7))
                )
                .padding(5)
                .opacity(isHovered ? 1 : 0)
                .blur(radius: isHovered || reduceMotion ? 0 : 3)
                .scaleEffect(isHovered || reduceMotion ? 1.0 : 0.92)
                .animation(reduceMotion ? .none : .spring(duration: 0.40, bounce: 0.08), value: isHovered)
            }
        }
        .frame(minWidth: 0, maxWidth: .infinity)
        .clipped()
        .contentShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .onHover { hovering in
            hoveredID = hovering ? item.id : (hoveredID == item.id ? nil : hoveredID)
        }
        .onTapGesture {
            if let actionId { onAction(actionId, #"{"index":\#(index)}"#) }
        }
        .accessibilityAddTraits(item.selected == true ? .isSelected : [])
        .onDrag {
            if let path = item.path, !path.isEmpty {
                return NSItemProvider(object: URL(fileURLWithPath: path) as NSURL)
            }
            return NSItemProvider(object: item.title as NSString)
        }
    }

    /// Two lines, so the ring shows on any picture or color.
    private func selectionRing(radius: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(look.onInk, lineWidth: 3.5)
            RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(look.ink, lineWidth: 2)
        }
        .allowsHitTesting(false)
    }

    private func miniCircleBtn(icon: String, label: String, tint: Color, tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            Image(systemName: icon)
                .font(.system(size: 8.5, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 18, height: 18)
                .background(Color.black.opacity(0.72), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .focusEffectDisabled()
    }
}

/// V4: Stacked Visual Deck (Overview & Expanded).
struct NotchVisualDeckView: View {
    @Environment(\.notchStyle) private var look
    let items: [VisualItem]
    let activeIndex: Int
    let compact: Bool
    let actionId: String?
    let stepActionId: String?
    let pinActionId: String?
    let removeActionId: String?
    let emptyTitle: String
    let emptySubtitle: String
    let onAction: (String, String?) -> Void

    @State private var isHovered = false

    var body: some View {
        if items.isEmpty {
            VisualEmptyWell(title: emptyTitle, subtitle: emptySubtitle, compact: compact)
        } else {
            let idx = max(0, min(items.count - 1, activeIndex))
            let item = items[idx]
            VStack(spacing: compact ? 0 : 8) {
                ZStack(alignment: .top) {
                    if items.count > 2 {
                        RoundedRectangle(cornerRadius: compact ? 8 : 11, style: .continuous)
                            .fill(look.wash(0.05))
                            .padding(.horizontal, compact ? 12 : 22)
                            .frame(height: compact ? 14 : 18)
                    }
                    if items.count > 1 {
                        RoundedRectangle(cornerRadius: compact ? 9 : 12, style: .continuous)
                            .fill(look.wash(0.08))
                            .padding(.horizontal, compact ? 6 : 11)
                            .padding(.top, compact ? 4 : 5)
                            .frame(height: compact ? 18 : 22)
                    }
                    deckFrontCard(item: item, index: idx)
                        .padding(.top, items.count > 1 ? (compact ? 9 : 11) : 0)
                }

                if !compact {
                    HStack {
                        stepButton(icon: "chevron.left", delta: -1)
                        Spacer()
                        Text("\(idx + 1) of \(items.count)")
                            .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(look.sub)
                        Spacer()
                        stepButton(icon: "chevron.right", delta: 1)
                    }
                }
            }
        }
    }

    private func deckFrontCard(item: VisualItem, index: Int) -> some View {
        let radius: CGFloat = compact ? 11 : 14
        let reduceMotion = MagnetiteMotion.reduceMotion
        return ZStack(alignment: .topTrailing) {
            VisualItemTileBody(item: item, compact: compact)
                .frame(minWidth: 0, maxWidth: .infinity)
                .frame(height: compact ? 104 : 136)
                .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .strokeBorder(look.wash(isHovered ? 0.30 : 0.16), lineWidth: 0.75)
                )

            if !compact && (pinActionId != nil || removeActionId != nil) {
                HStack(spacing: 3) {
                    if let pinActionId {
                        deckBtn(
                            icon: item.pinned == true ? "pin.fill" : "pin",
                            label: item.pinned == true ? "Unpin \(item.title)" : "Pin \(item.title)",
                            tint: item.pinned == true ? MagnetiteColor.warning : .white
                        ) { onAction(pinActionId, #"{"index":\#(index)}"#) }
                    }
                    if let removeActionId {
                        deckBtn(icon: "xmark", label: "Remove \(item.title)", tint: .white) {
                            onAction(removeActionId, #"{"index":\#(index)}"#)
                        }
                    }
                }
                .padding(3)
                .background(
                    Capsule()
                        .fill(Color(red: 10 / 255, green: 10 / 255, blue: 14 / 255).opacity(0.82))
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 0.7))
                )
                .padding(7)
                .opacity(isHovered ? 1 : 0)
                .blur(radius: isHovered || reduceMotion ? 0 : 3)
                .scaleEffect(isHovered || reduceMotion ? 1.0 : 0.92)
                .animation(reduceMotion ? .none : .spring(duration: 0.40, bounce: 0.08), value: isHovered)
            }
        }
        .frame(minWidth: 0, maxWidth: .infinity)
        .clipped()
        .onHover { isHovered = $0 }
        .onTapGesture {
            if let actionId { onAction(actionId, #"{"index":\#(index)}"#) }
        }
        .accessibilityAddTraits(item.selected == true ? .isSelected : [])
        .onDrag {
            if let path = item.path, !path.isEmpty {
                return NSItemProvider(object: URL(fileURLWithPath: path) as NSURL)
            }
            return NSItemProvider(object: item.title as NSString)
        }
    }

    private func stepButton(icon: String, delta: Int) -> some View {
        Button {
            if let stepActionId { onAction(stepActionId, #"{"delta":\#(delta)}"#) }
        } label: {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(look.sub)
                .frame(width: 24, height: 24)
                .background(look.wash(0.06), in: Circle())
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.86))
        .accessibilityLabel(delta < 0 ? "Previous item" : "Next item")
        .focusEffectDisabled()
    }

    private func deckBtn(icon: String, label: String, tint: Color, tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 20, height: 20)
                .background(Color.black.opacity(0.72), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .focusEffectDisabled()
    }
}

private struct VisualEmptyWell: View {
    @Environment(\.notchStyle) private var look
    let title: String
    let subtitle: String
    let compact: Bool

    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: "tray.and.arrow.down")
                .font(.system(size: compact ? 16 : 18, weight: .regular))
                .foregroundStyle(look.sub)
                .accessibilityHidden(true)
            Text(title)
                .font(.system(size: compact ? 11 : 12, weight: .semibold))
                .foregroundStyle(look.ink)
            Text(subtitle)
                .font(.system(size: compact ? 9.5 : 10.5))
                .foregroundStyle(look.sub)
        }
        .accessibilityElement(children: .combine)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 8)
        .padding(.vertical, compact ? 14 : 20)
        .frame(maxWidth: .infinity, minHeight: compact ? nil : 132, maxHeight: compact ? .infinity : 132)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                .foregroundStyle(look.wash(0.20))
        )
    }
}

private extension Color {
    static func hexSwatch(_ hex: String) -> (color: Color, isLight: Bool)? {
        let cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "")
        guard cleaned.count == 6, let val = UInt64(cleaned, radix: 16) else { return nil }
        let r = Double((val >> 16) & 0xFF) / 255.0
        let g = Double((val >> 8) & 0xFF) / 255.0
        let b = Double(val & 0xFF) / 255.0
        let luminance = 0.299 * r + 0.587 * g + 0.114 * b
        return (Color(red: r, green: g, blue: b), luminance > 0.55)
    }
}
