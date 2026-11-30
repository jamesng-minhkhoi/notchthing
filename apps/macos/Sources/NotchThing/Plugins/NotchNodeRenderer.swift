import SwiftUI

/// Native SwiftUI renderer for NotchThing's Declarative `NotchNode` tree.
public struct NotchNodeRenderer: View {
    public let node: NotchNode
    public let onAction: (String, String?) -> Void

    public init(node: NotchNode, onAction: @escaping (String, String?) -> Void) {
        self.node = node
        self.onAction = onAction
    }

    public var body: some View {
        switch node {
        case let .hstack(spacing, align, padding, children):
            HStack(alignment: verticalAlignment(align), spacing: CGFloat(spacing ?? 8)) {
                ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                    NotchNodeRenderer(node: child, onAction: onAction)
                }
            }
            .padding(CGFloat(padding ?? 0))

        case let .vstack(spacing, align, padding, children):
            VStack(alignment: horizontalAlignment(align), spacing: CGFloat(spacing ?? 6)) {
                ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                    NotchNodeRenderer(node: child, onAction: onAction)
                }
            }
            .padding(CGFloat(padding ?? 0))

        case let .grid(columns, spacing, children):
            let gridItems = Array(repeating: GridItem(.flexible(), spacing: CGFloat(spacing ?? 8)), count: max(1, columns))
            LazyVGrid(columns: gridItems, spacing: CGFloat(spacing ?? 8)) {
                ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                    NotchNodeRenderer(node: child, onAction: onAction)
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
            let isNumeric = size == .hero || mono == true
            Text(value)
                .font(resolvedFont(size: size, weight: weight, mono: mono ?? false))
                .foregroundStyle(resolvedColor(color ?? .primary))
                .lineLimit(lines)
                .contentTransition(isNumeric && !MagnetiteMotion.reduceMotion ? .numericText(countsDown: true) : .identity)
                .animation(isNumeric && !MagnetiteMotion.reduceMotion ? .snappy(duration: 0.28) : .none, value: value)

        case let .icon(sfSymbol, color, size):
            if sfSymbol.hasPrefix("brand:") {
                NotchBrandGlyph(token: sfSymbol, tint: resolvedColor(color ?? .primary), size: CGFloat(size ?? 13))
            } else if sfSymbol.hasPrefix("status:") {
                NotchStatusGlyph(token: sfSymbol, tint: resolvedColor(color ?? .primary))
            } else {
                Image(systemName: sfSymbol)
                    .font(.system(size: CGFloat(size ?? 13), weight: .medium))
                    .foregroundStyle(resolvedColor(color ?? .primary))
            }

        case let .image(src, size, radius):
            let dim = CGFloat(size ?? 36)
            AsyncImage(url: URL(string: src)) { img in
                img.resizable().scaledToFill()
            } placeholder: {
                Color.white.opacity(0.1)
            }
            .frame(width: dim, height: dim)
            .clipShape(RoundedRectangle(cornerRadius: CGFloat(radius ?? 8), style: .continuous))

        case let .badge(label, color, pulse):
            HStack(spacing: 5) {
                if pulse == true {
                    PulsingBadgeDot(color: resolvedColor(color ?? .green))
                } else {
                    Circle()
                        .fill(resolvedColor(color ?? .green))
                        .frame(width: 6, height: 6)
                }
                Text(label)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.9))
                    .lineLimit(1)
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Color.white.opacity(0.08), in: Capsule())

        case let .progress(value, color, _, _):
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.14))
                    Capsule()
                        .fill(resolvedColor(color ?? .green))
                        .frame(width: geo.size.width * CGFloat(max(0, min(1, value))))
                }
            }
            .frame(height: 4)

        case let .ring(value, label, color, size):
            let dim = CGFloat(size ?? 64)
            let clamped = max(0, min(1, value))
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.10), lineWidth: 4)
                Circle()
                    .trim(from: 0, to: clamped)
                    .stroke(resolvedColor(color ?? .amber), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.35), value: clamped)
                if let label, !label.isEmpty {
                    Text(label)
                        .font(.system(size: max(11, dim * 0.21), weight: .semibold, design: .monospaced))
                        .foregroundStyle(Color.white)
                        .monospacedDigit()
                }
            }
            .frame(width: dim, height: dim)

        case let .ruler(value, ticks, color):
            NotchPrecisionRuler(
                value: value,
                ticks: ticks ?? 41,
                accent: resolvedColor(color ?? .amber)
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
            .tint(resolvedColor(color ?? .green))
            .controlSize(.mini)

        case let .toggle(label, value, actionId):
            HStack {
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.9))
                Spacer()
                Toggle("", isOn: Binding(
                    get: { value },
                    set: { newVal in onAction(actionId, #"{"value":\#(newVal)}"#) }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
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
            .foregroundStyle(Color.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .onSubmit {
                if let submit = submitActionId {
                    onAction(submit, nil)
                }
            }

        case let .waveform(active, color):
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(0..<4, id: \.self) { idx in
                    Capsule()
                        .fill(resolvedColor(color ?? .green))
                        .frame(width: 2.5, height: active ? CGFloat([6, 12, 9, 11][idx]) : 3)
                }
            }
            .frame(height: 12)

        case let .button(label, icon, style, actionId, payloadJSON):
            if style == "orb" || style == "orb_amber" || style == "orb_amber_solid" {
                NotchOrbButton(
                    label: label,
                    icon: icon,
                    style: style ?? "orb",
                    amber: resolvedColor(.amber)
                ) {
                    onAction(actionId, payloadJSON)
                }
            } else {
                Button {
                    onAction(actionId, payloadJSON)
                } label: {
                    renderedButtonLabel(label: label, icon: icon, style: style)
                }
                .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.95))
                .focusEffectDisabled()
            }

        case let .dropzone(label, _):
            HStack(spacing: 6) {
                Image(systemName: "arrow.down.circle")
                    .font(.system(size: 12))
                Text(label)
                    .font(.system(size: 11.5, weight: .medium))
            }
            .foregroundStyle(Color.white.opacity(0.75))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .foregroundStyle(Color.white.opacity(0.24))
            )
        }
    }

    @ViewBuilder
    private func renderedButtonLabel(label: String, icon: String?, style: String?) -> some View {
        let amber = resolvedColor(.amber)
        switch style {
        case "text_active", "text_muted":
            let active = style == "text_active"
            VStack(spacing: 3) {
                Text(label)
                    .font(.system(size: 10.5, weight: active ? .bold : .medium))
                    .foregroundStyle(active ? amber : Color.white.opacity(0.38))
                Capsule(style: .continuous)
                    .fill(amber)
                    .frame(width: active ? 16 : 0, height: 2)
                    .shadow(color: active ? amber.opacity(0.75) : .clear, radius: 4)
                    .opacity(active ? 1 : 0)
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
            .animation(MagnetiteMotion.morph, value: active)
        default:
            HStack(spacing: 4) {
                if let icon {
                    Image(systemName: icon).font(.system(size: 11, weight: .medium))
                }
                Text(label).font(.system(size: 11.5, weight: .medium))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(buttonBackground(style), in: Capsule())
            .foregroundStyle(style == "primary" ? Color.black : Color.white)
        }
    }

    private func buttonBackground(_ style: String?) -> Color {
        switch style {
        case "primary": return .white
        case "ghost": return .clear
        default: return Color.white.opacity(0.12)
        }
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

    private func resolvedFont(size: NotchTextSize?, weight: String?, mono: Bool) -> Font {
        if size == .hero {
            return .system(size: 44, weight: .semibold, design: .rounded).monospacedDigit()
        }
        let pt: CGFloat = switch size {
        case .xs: 11
        case .sm: 12.5
        case .md, .none: 14
        case .lg: 18
        case .xl: 26
        case .hero: 44
        }
        let w: Font.Weight = switch weight {
        case "semibold": .semibold
        case "medium": .medium
        default: .regular
        }
        return mono
            ? .system(size: pt, weight: w, design: .monospaced).monospacedDigit()
            : .system(size: pt, weight: w)
    }

    private func resolvedColor(_ token: NotchColorToken) -> Color {
        switch token {
        case .primary: return Color(red: 0.93, green: 0.93, blue: 0.94)
        case .secondary: return Color.white.opacity(0.72)
        case .muted: return Color(red: 0.56, green: 0.56, blue: 0.58)
        case .green: return Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255)
        case .amber: return Color(red: 1.0, green: 159 / 255, blue: 10 / 255)
        case .blue: return Color(red: 10 / 255, green: 132 / 255, blue: 1.0)
        case .purple: return Color(red: 191 / 255, green: 90 / 255, blue: 242 / 255)
        case .red: return Color(red: 1.0, green: 69 / 255, blue: 58 / 255)
        }
    }
}
