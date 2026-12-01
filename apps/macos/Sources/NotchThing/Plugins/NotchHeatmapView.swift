import SwiftUI

/// Declarative column-major activity heatmap (`rows: 7` for multi-week grids, `rows: 1` for 7-day strips).
struct NotchHeatmapView: View {
    let cells: [Int]
    let rows: Int
    let color: Color
    let cellSize: CGFloat
    let spacing: CGFloat
    let todayIndex: Int?
    let cellLabels: [String]?

    @State private var hoveredIndex: Int?

    var body: some View {
        let rowCount = max(1, rows)
        let colCount = max(1, Int(ceil(Double(cells.count) / Double(rowCount))))
        let radius = max(2, cellSize * 0.28)

        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: spacing) {
                ForEach(0..<colCount, id: \.self) { col in
                    VStack(spacing: spacing) {
                        ForEach(0..<rowCount, id: \.self) { row in
                            let idx = col * rowCount + row
                            if idx < cells.count {
                                cellView(value: cells[idx], index: idx, radius: radius)
                            } else {
                                Color.clear.frame(width: cellSize, height: cellSize)
                            }
                        }
                    }
                }
            }

            if let idx = hoveredIndex,
               let labels = cellLabels,
               idx >= 0,
               idx < labels.count,
               !labels[idx].isEmpty {
                Text(labels[idx])
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(MagnetiteColor.textSecondary)
                    .transition(.opacity)
            }
        }
        .animation(MagnetiteMotion.reduceMotion ? .none : .easeOut(duration: 0.14), value: hoveredIndex)
    }

    @ViewBuilder
    private func cellView(value: Int, index: Int, radius: CGFloat) -> some View {
        let isFuture = value < 0
        let isDone = value > 0
        let isToday = todayIndex == index
        let isHovered = hoveredIndex == index && !isFuture

        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(isFuture ? Color.clear : (isDone ? color : color.opacity(0.14)))
            .frame(width: cellSize, height: cellSize)
            .overlay {
                if isToday {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .strokeBorder(
                            Color.white.opacity(isDone ? 0.45 : 0.58),
                            lineWidth: 1
                        )
                }
            }
            .scaleEffect(isHovered && !MagnetiteMotion.reduceMotion ? 1.32 : 1.0)
            .animation(
                MagnetiteMotion.reduceMotion ? .linear(duration: 0.12) : MagnetiteMotion.snap,
                value: isDone
            )
            .animation(
                MagnetiteMotion.reduceMotion ? .linear(duration: 0.12) : MagnetiteMotion.snap,
                value: isHovered
            )
            .onHover { hovering in
                guard !isFuture else { return }
                hoveredIndex = hovering ? index : (hoveredIndex == index ? nil : hoveredIndex)
            }
    }
}

/// HabitKit-style rounded check square with tactile press, snap pop, and blur-in checkmark.
struct NotchCheckButton: View {
    let checked: Bool
    let tint: Color
    let size: CGFloat
    let accessibilityLabel: String
    let action: () -> Void

    @State private var popScale: CGFloat = 1.0

    var body: some View {
        let radius = max(5, size * 0.30)
        Button {
            if !checked && !MagnetiteMotion.reduceMotion {
                popScale = 1.18
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                    withAnimation(MagnetiteMotion.snap) { popScale = 1.0 }
                }
            }
            action()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(checked ? tint : tint.opacity(0.16))
                Image(systemName: "checkmark")
                    .font(.system(size: max(9, size * 0.44), weight: .bold))
                    .foregroundStyle(Color(red: 5 / 255, green: 6 / 255, blue: 8 / 255))
                    .opacity(checked ? 1 : 0)
                    .scaleEffect(checked ? 1 : 0.55)
                    .blur(radius: checked || MagnetiteMotion.reduceMotion ? 0 : 2)
            }
            .frame(width: size, height: size)
            .scaleEffect(popScale)
            .animation(
                MagnetiteMotion.reduceMotion ? .easeOut(duration: 0.15) : MagnetiteMotion.snap,
                value: checked
            )
        }
        .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.86))
        .focusEffectDisabled()
        .accessibilityLabel(accessibilityLabel.isEmpty ? "Toggle check" : accessibilityLabel)
        .accessibilityValue(checked ? "Done" : "Not done")
    }
}

/// Color-coded page indicator dots with optional tap-to-jump action.
struct NotchPagerView: View {
    let count: Int
    let activeIndex: Int
    let dotColors: [Color?]
    let onSelect: ((Int) -> Void)?

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<max(0, count), id: \.self) { index in
                let isCurrent = index == activeIndex
                let filledColor = index < dotColors.count ? dotColors[index] : nil
                let strokeColor = filledColor ?? Color.white.opacity(0.35)

                Button {
                    onSelect?(index)
                } label: {
                    Capsule(style: .continuous)
                        .fill(filledColor ?? Color.clear)
                        .overlay {
                            if filledColor == nil {
                                Capsule(style: .continuous)
                                    .strokeBorder(strokeColor, lineWidth: 1.25)
                            }
                        }
                        .frame(width: isCurrent ? 18 : 7, height: 7)
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .disabled(onSelect == nil)
                .animation(
                    MagnetiteMotion.reduceMotion ? .linear(duration: 0.12) : MagnetiteMotion.snap,
                    value: isCurrent
                )
            }
        }
    }
}
