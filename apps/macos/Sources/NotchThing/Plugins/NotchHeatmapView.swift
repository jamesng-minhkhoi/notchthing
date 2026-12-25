import SwiftUI

/// Declarative column-major activity heatmap (`rows: 7` for multi-week grids, `rows: 1` for 7-day strips)
/// with diagonal wave bloom, spatial neighbor hover ripple, intensity shading, and click-to-pin day readout.
struct NotchHeatmapView: View {
    @Environment(\.notchStyle) private var look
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
        let labels = cellLabels ?? []
        let hasLabels = labels.contains { !$0.isEmpty }
        let activeLabelIdx = hoveredIndex ?? pinnedIndex
        let activeLabel: String? = {
            guard let idx = activeLabelIdx, idx >= 0, idx < labels.count, !labels[idx].isEmpty else {
                return nil
            }
            return labels[idx]
        }()

        VStack(alignment: .leading, spacing: 5) {
            if colCount >= 14 {
                GeometryReader { geo in
                    let totalSpacing = spacing * CGFloat(max(0, colCount - 1))
                    let fitCell = min(14.5, max(cellSize, (geo.size.width - totalSpacing) / CGFloat(colCount)))
                    let neededHeight = CGFloat(rowCount) * fitCell + spacing * CGFloat(max(0, rowCount - 1))
                    heatmapGrid(colCount: colCount, rowCount: rowCount, maxValue: maxValue, resolvedCell: fitCell)
                        .onAppear { measuredHeight = neededHeight }
                        .onChange(of: geo.size.width) { _, _ in measuredHeight = neededHeight }
                }
                .frame(height: measuredHeight ?? (CGFloat(rowCount) * max(cellSize, 12.5) + spacing * CGFloat(max(0, rowCount - 1))))
            } else {
                heatmapGrid(colCount: colCount, rowCount: rowCount, maxValue: maxValue, resolvedCell: cellSize)
            }

            if hasLabels {
                Text(activeLabel ?? "Hover a cell to inspect · Click to pin")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(
                        activeLabel == nil
                            ? look.faint
                            : (hoveredIndex != nil ? look.text(0.90) : look.sub)
                    )
                    .lineLimit(1)
                    .frame(height: 15, alignment: .leading)
                    .animation(reduceMotion ? .none : .easeOut(duration: 0.14), value: activeLabel)
            }
        }
        .onAppear {
            guard !bloomed else { return }
            bloomed = true
        }
    }

    private func heatmapGrid(colCount: Int, rowCount: Int, maxValue: Int, resolvedCell: CGFloat) -> some View {
        let radius = look.segmented ? 1 : max(2, resolvedCell * 0.28)
        let pad = spacing / 2
        return HStack(spacing: 0) {
            ForEach(0..<colCount, id: \.self) { col in
                VStack(spacing: 0) {
                    ForEach(0..<rowCount, id: \.self) { row in
                        let idx = col * rowCount + row
                        if idx < cells.count {
                            cellView(
                                spec: HeatmapCellSpec(
                                    index: idx,
                                    col: col,
                                    row: row,
                                    rowCount: rowCount,
                                    maxValue: maxValue,
                                    resolvedCell: resolvedCell,
                                    radius: radius
                                )
                            )
                        } else {
                            Color.clear
                                .frame(width: resolvedCell, height: resolvedCell)
                                .padding(pad)
                        }
                    }
                }
            }
        }
        .padding(-pad)
        .onHover { hovering in
            if !hovering { hoveredIndex = nil }
        }
    }

    private func fillColor(value: Int, maxValue: Int) -> Color {
        if value < 0 { return .clear }
        if value == 0 { return look.wash(0.06) }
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

    private struct HeatmapCellSpec {
        let index: Int
        let col: Int
        let row: Int
        let rowCount: Int
        let maxValue: Int
        let resolvedCell: CGFloat
        let radius: CGFloat
    }

    private func cellScale(isFuture: Bool, isHovered: Bool, isAdj: Bool) -> CGFloat {
        if reduceMotion { return 1.0 }
        if !bloomed { return 0.72 }
        if isFuture { return 1.0 }
        if isHovered { return 1.38 }
        return isAdj ? 1.14 : 1.0
    }

    private func cellBorderOpacity(isPinned: Bool, isToday: Bool, isDone: Bool) -> Double {
        if isPinned { return 0.88 }
        if isToday { return isDone ? 0.45 : 0.58 }
        return 0
    }

    @ViewBuilder
    private func cellView(spec: HeatmapCellSpec) -> some View {
        let value = cells[spec.index]
        let isFuture = value < 0
        let isHovered = hoveredIndex == spec.index && !isFuture
        let isPinned = pinnedIndex == spec.index && !isFuture
        let isAdj = !isHovered && !isFuture && isNeighbor(col: spec.col, row: spec.row, rowCount: spec.rowCount)
        let borderAlpha = cellBorderOpacity(isPinned: isPinned, isToday: todayIndex == spec.index, isDone: value > 0)
        let bloomDelay = reduceMotion ? 0 : min(0.45, Double(spec.col) * 0.012 + Double(spec.row) * 0.008)

        RoundedRectangle(cornerRadius: spec.radius, style: .continuous)
            .fill(fillColor(value: value, maxValue: spec.maxValue))
            .frame(width: spec.resolvedCell, height: spec.resolvedCell)
            .overlay {
                if borderAlpha > 0 {
                    RoundedRectangle(cornerRadius: spec.radius, style: .continuous)
                        .strokeBorder(look.wash(borderAlpha), lineWidth: isPinned ? 1.2 : 1)
                }
            }
            .shadow(color: isHovered && value > 0 && !reduceMotion && look.isStandard ? color.opacity(0.55) : .clear, radius: isHovered ? 5 : 0)
            .opacity(bloomed || reduceMotion ? 1 : 0)
            .scaleEffect(cellScale(isFuture: isFuture, isHovered: isHovered, isAdj: isAdj))
            .zIndex(isHovered ? 2 : (isAdj ? 1 : 0))
            .animation(reduceMotion ? .none : .spring(duration: 0.42, bounce: 0.06).delay(bloomed ? 0 : bloomDelay), value: bloomed)
            .animation(reduceMotion ? .none : .spring(duration: 0.34, bounce: 0.08), value: hoveredIndex)
            .animation(reduceMotion ? .none : .spring(duration: 0.28, bounce: 0.05), value: isPinned)
            .padding(spacing / 2)
            .contentShape(Rectangle())
            .onHover { hovering in
                guard !isFuture else { return }
                hoveredIndex = hovering ? spec.index : (hoveredIndex == spec.index ? nil : hoveredIndex)
            }
            .onTapGesture {
                guard !isFuture else { return }
                pinnedIndex = (pinnedIndex == spec.index) ? nil : spec.index
            }
    }
}

/// HabitKit-style rounded check square with tactile press, snap pop, expanding ripple halo, and blur-in checkmark.
struct NotchCheckButton: View {
    let checked: Bool
    let tint: Color
    var glyph = Color(red: 5 / 255, green: 6 / 255, blue: 8 / 255)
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
                    .strokeBorder(tint.opacity(checked ? 0 : 0.6), lineWidth: 1.5)
                Image(systemName: "checkmark")
                    .font(.system(size: max(9, size * 0.44), weight: .bold))
                    .foregroundStyle(glyph)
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
    @Environment(\.notchStyle) private var look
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
                let strokeColor = filledColor ?? look.wash(isHovered ? 0.65 : 0.35)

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
