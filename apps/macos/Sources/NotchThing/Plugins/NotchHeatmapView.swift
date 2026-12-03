import SwiftUI

/// Declarative column-major activity heatmap (`rows: 7` for multi-week grids, `rows: 1` for 7-day strips)
/// with diagonal wave bloom, spatial neighbor hover ripple, intensity shading, and click-to-pin day readout.
struct NotchHeatmapView: View {
    let cells: [Int]
    let rows: Int
    let color: Color
    let cellSize: CGFloat
    let spacing: CGFloat
    let todayIndex: Int?
    let cellLabels: [String]?

    @State private var hoveredIndex: Int?
    @State private var pinnedIndex: Int?
    @State private var bloomed = false
    @State private var measuredHeight: CGFloat?

    private var reduceMotion: Bool { MagnetiteMotion.reduceMotion }

    var body: some View {
        let rowCount = max(1, rows)
        let colCount = max(1, Int(ceil(Double(cells.count) / Double(rowCount))))
        let maxValue = cells.max() ?? 1
        let activeLabelIdx = hoveredIndex ?? pinnedIndex

        VStack(alignment: .leading, spacing: 5) {
            if colCount >= 14 {
                GeometryReader { geo in
                    let totalSpacing = spacing * CGFloat(max(0, colCount - 1))
                    let fitCell = min(14.5, max(cellSize, floor(((geo.size.width - totalSpacing) / CGFloat(colCount)) * 2) / 2))
                    let neededHeight = CGFloat(rowCount) * fitCell + spacing * CGFloat(max(0, rowCount - 1))
                    heatmapGrid(colCount: colCount, rowCount: rowCount, maxValue: maxValue, resolvedCell: fitCell)
                        .onAppear { measuredHeight = neededHeight }
                        .onChange(of: geo.size.width) { _, _ in measuredHeight = neededHeight }
                }
                .frame(height: measuredHeight ?? (CGFloat(rowCount) * max(cellSize, 12.5) + spacing * CGFloat(max(0, rowCount - 1))))
            } else {
                heatmapGrid(colCount: colCount, rowCount: rowCount, maxValue: maxValue, resolvedCell: cellSize)
            }

            if let idx = activeLabelIdx,
               let labels = cellLabels,
               idx >= 0,
               idx < labels.count,
               !labels[idx].isEmpty {
                Text(labels[idx])
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(hoveredIndex != nil ? Color.white.opacity(0.88) : MagnetiteColor.textSecondary)
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? .none : .easeOut(duration: 0.16), value: activeLabelIdx)
        .onAppear {
            guard !bloomed else { return }
            bloomed = true
        }
    }

    private func heatmapGrid(colCount: Int, rowCount: Int, maxValue: Int, resolvedCell: CGFloat) -> some View {
        let radius = max(2, resolvedCell * 0.28)
        return HStack(spacing: spacing) {
            ForEach(0..<colCount, id: \.self) { col in
                VStack(spacing: spacing) {
                    ForEach(0..<rowCount, id: \.self) { row in
                        let idx = col * rowCount + row
                        if idx < cells.count {
                            cellView(
                                value: cells[idx],
                                maxValue: maxValue,
                                index: idx,
                                col: col,
                                row: row,
                                rowCount: rowCount,
                                resolvedCell: resolvedCell,
                                radius: radius
                            )
                        } else {
                            Color.clear.frame(width: resolvedCell, height: resolvedCell)
                        }
                    }
                }
            }
        }
    }

    private func fillColor(value: Int, maxValue: Int) -> Color {
        if value < 0 { return .clear }
        if value == 0 { return Color.white.opacity(0.06) }
        if maxValue <= 1 { return color }
        let ratio = Double(value) / Double(max(1, maxValue))
        let alpha: Double = ratio >= 0.75 ? 0.94 : (ratio >= 0.45 ? 0.66 : (ratio >= 0.2 ? 0.42 : 0.24))
        return color.opacity(alpha)
    }

    private func isNeighbor(col: Int, row: Int, rowCount: Int) -> Bool {
        guard let hIdx = hoveredIndex else { return false }
        let hCol = hIdx / rowCount
        let hRow = hIdx % rowCount
        return abs(hCol - col) + abs(hRow - row) == 1
    }

    @ViewBuilder
    private func cellView(
        value: Int,
        maxValue: Int,
        index: Int,
        col: Int,
        row: Int,
        rowCount: Int,
        resolvedCell: CGFloat,
        radius: CGFloat
    ) -> some View {
        let isFuture = value < 0
        let isDone = value > 0
        let isToday = todayIndex == index
        let isHovered = hoveredIndex == index && !isFuture
        let isPinned = pinnedIndex == index && !isFuture
        let isAdj = !isHovered && !isFuture && isNeighbor(col: col, row: row, rowCount: rowCount)
        let targetScale: CGFloat = {
            if !bloomed && !reduceMotion { return 0.72 }
            if reduceMotion { return 1.0 }
            if isHovered { return 1.38 }
            if isAdj { return 1.14 }
            return 1.0
        }()
        let bloomDelay = reduceMotion ? 0 : min(0.45, Double(col) * 0.012 + Double(row) * 0.008)

        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(fillColor(value: value, maxValue: maxValue))
            .frame(width: resolvedCell, height: resolvedCell)
            .overlay {
                if isPinned {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.88), lineWidth: 1.2)
                } else if isToday {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .strokeBorder(Color.white.opacity(isDone ? 0.45 : 0.58), lineWidth: 1)
                }
            }
            .shadow(color: isHovered && isDone && !reduceMotion ? color.opacity(0.55) : .clear, radius: isHovered ? 5 : 0)
            .opacity(bloomed || reduceMotion ? 1 : 0)
            .scaleEffect(targetScale)
            .zIndex(isHovered ? 2 : (isAdj ? 1 : 0))
            .animation(
                reduceMotion ? .none : .spring(duration: 0.42, bounce: 0.06).delay(bloomed ? 0 : bloomDelay),
                value: bloomed
            )
            .animation(
                reduceMotion ? .none : .spring(duration: 0.34, bounce: 0.08),
                value: hoveredIndex
            )
            .animation(
                reduceMotion ? .none : .spring(duration: 0.28, bounce: 0.05),
                value: isPinned
            )
            .onHover { hovering in
                guard !isFuture else { return }
                hoveredIndex = hovering ? index : (hoveredIndex == index ? nil : hoveredIndex)
            }
            .onTapGesture {
                guard !isFuture else { return }
                pinnedIndex = (pinnedIndex == index) ? nil : index
            }
    }
}

/// HabitKit-style rounded check square with tactile press, snap pop, expanding ripple halo, and blur-in checkmark.
struct NotchCheckButton: View {
    let checked: Bool
    let tint: Color
    let size: CGFloat
    let accessibilityLabel: String
    let action: () -> Void

    @State private var popScale: CGFloat = 1.0
    @State private var ringScale: CGFloat = 0.85
    @State private var ringOpacity: Double = 0

    var body: some View {
        let radius = max(5, size * 0.30)
        Button {
            if !checked && !MagnetiteMotion.reduceMotion {
                popScale = 1.16
                ringScale = 0.86
                ringOpacity = 0.82
                withAnimation(.spring(duration: 0.50, bounce: 0.04)) {
                    ringScale = 1.48
                    ringOpacity = 0
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                    withAnimation(MagnetiteMotion.snap) { popScale = 1.0 }
                }
            }
            action()
        } label: {
            ZStack {
                if !MagnetiteMotion.reduceMotion {
                    RoundedRectangle(cornerRadius: radius + 2, style: .continuous)
                        .strokeBorder(tint, lineWidth: 1.8)
                        .frame(width: size, height: size)
                        .scaleEffect(ringScale)
                        .opacity(ringOpacity)
                        .allowsHitTesting(false)
                }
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

/// Color-coded page indicator dots with smooth visionOS pill elongation and hover lift.
struct NotchPagerView: View {
    let count: Int
    let activeIndex: Int
    let dotColors: [Color?]
    let onSelect: ((Int) -> Void)?

    @State private var hoveredIndex: Int?

    var body: some View {
        let reduceMotion = MagnetiteMotion.reduceMotion
        HStack(spacing: 6) {
            ForEach(0..<max(0, count), id: \.self) { index in
                let isCurrent = index == activeIndex
                let isHovered = hoveredIndex == index
                let filledColor = index < dotColors.count ? dotColors[index] : nil
                let strokeColor = filledColor ?? Color.white.opacity(isHovered ? 0.65 : 0.35)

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
                        .frame(width: isCurrent ? 20 : 7, height: 7)
                        .scaleEffect(isHovered && !reduceMotion ? 1.18 : 1.0)
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .disabled(onSelect == nil)
                .onHover { hovering in
                    hoveredIndex = hovering ? index : (hoveredIndex == index ? nil : hoveredIndex)
                }
                .animation(
                    reduceMotion ? .none : .spring(duration: 0.42, bounce: 0.08),
                    value: isCurrent
                )
                .animation(
                    reduceMotion ? .none : .spring(duration: 0.28, bounce: 0.08),
                    value: isHovered
                )
            }
        }
    }
}
