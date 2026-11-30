import SwiftUI

/// Unified animatable silhouette that seamlessly morphs between:
/// - Bezel-anchored Notch (concave top ears, open top edge, rounded bottom)
/// - Detached Floating Pill (zero ears, convex rounded capsule on all 4 corners)
/// - Expanded HUD (wide concave top ears, 24pt bottom radius)
struct NotchMorphShape: Shape {
    var topEarRadius: CGFloat
    var topCornerRadius: CGFloat
    var bottomRadius: CGFloat
    var closeTop: Bool = true
    var inset: CGFloat = 0

    var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(topEarRadius, AnimatablePair(topCornerRadius, bottomRadius)) }
        set {
            topEarRadius = newValue.first
            topCornerRadius = newValue.second.first
            bottomRadius = newValue.second.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let w = max(0, rect.width)
        let h = max(0, rect.height)
        guard w > 1, h > 1 else { return Path() }

        let ty = inset
        let by = max(ty, h - inset)
        let innerH = max(0, by - ty)

        let ear = min(max(0, topEarRadius), w * 0.25, innerH * 0.45)
        let lx = ear + inset
        let rx = max(lx, w - ear - inset)
        let spanW = max(0, rx - lx)

        let tr = min(max(0, topCornerRadius), spanW * 0.5, innerH * 0.5)
        let br = min(max(0, bottomRadius), spanW * 0.5, max(0, innerH - ear - tr))

        let leftTopStart = CGPoint(x: lx + tr - ear, y: ty)
        let leftTopEnd = CGPoint(x: lx, y: ty + ear + tr)
        let rightTopStart = CGPoint(x: rx, y: ty + ear + tr)
        let rightTopEnd = CGPoint(x: rx - tr + ear, y: ty)

        var path = Path()
        path.move(to: leftTopStart)

        if ear > 0.01 || tr > 0.01 {
            path.addCurve(
                to: leftTopEnd,
                control1: CGPoint(x: lx + tr * 0.42 - ear * 0.38, y: ty),
                control2: CGPoint(x: lx, y: ty + ear * 0.35 + tr * 0.42)
            )
        }

        path.addLine(to: CGPoint(x: lx, y: by - br))
        if br > 0.01 {
            path.addCurve(
                to: CGPoint(x: lx + br, y: by),
                control1: CGPoint(x: lx, y: by - br * 0.42),
                control2: CGPoint(x: lx + br * 0.42, y: by)
            )
        }

        path.addLine(to: CGPoint(x: rx - br, y: by))
        if br > 0.01 {
            path.addCurve(
                to: CGPoint(x: rx, y: by - br),
                control1: CGPoint(x: rx - br * 0.42, y: by),
                control2: CGPoint(x: rx, y: by - br * 0.42)
            )
        }

        path.addLine(to: rightTopStart)
        if ear > 0.01 || tr > 0.01 {
            path.addCurve(
                to: rightTopEnd,
                control1: CGPoint(x: rx, y: ty + ear * 0.35 + tr * 0.42),
                control2: CGPoint(x: rx - tr * 0.42 + ear * 0.38, y: ty)
            )
        }

        if closeTop || tr > 0.5 {
            path.closeSubpath()
        }
        return path
    }
}

/// Pure, testable geometry state for the unified Notch ↔ Pill ↔ Expanded morph container.
struct NotchMorphMetrics: Equatable {
    let topEarRadius: CGFloat
    let topCornerRadius: CGFloat
    let bottomRadius: CGFloat
    let topOffset: CGFloat
    let targetWidth: CGFloat?
    let targetHeight: CGFloat?
    let closeTopStroke: Bool

    static func resolve(
        isExpanded: Bool,
        isStudioOverview: Bool,
        useNotchStyle: Bool,
        hasHardwareNotch: Bool,
        hardwareNotchHeight: CGFloat,
        isAdPlaying: Bool,
        collapsedWidth: CGFloat,
        collapsedHeight: CGFloat,
        expandedWidth: CGFloat,
        cornerRadius: CGFloat,
        pillTopOffset: CGFloat
    ) -> NotchMorphMetrics {
        let isPill = !isExpanded && !useNotchStyle
        let pillRadius = min(cornerRadius * 1.4, collapsedHeight / 2)
        let topEar: CGFloat = isExpanded ? 11 : (useNotchStyle ? 7 : 0)
        let topCorner: CGFloat = isPill ? pillRadius : 0
        let bottomRad: CGFloat = isExpanded ? MagnetiteRadius.hud : (useNotchStyle ? cornerRadius : pillRadius)

        let width: CGFloat? = if isExpanded {
            isStudioOverview ? 744 : expandedWidth + 22
        } else if useNotchStyle {
            hasHardwareNotch ? nil : collapsedWidth + 14
        } else {
            isAdPlaying ? collapsedWidth + 16 : collapsedWidth
        }

        let height: CGFloat? = isExpanded
            ? nil
            : (useNotchStyle && hasHardwareNotch ? hardwareNotchHeight : collapsedHeight)

        return NotchMorphMetrics(
            topEarRadius: topEar,
            topCornerRadius: topCorner,
            bottomRadius: bottomRad,
            topOffset: isPill ? pillTopOffset : 0,
            targetWidth: width,
            targetHeight: height,
            closeTopStroke: isPill
        )
    }
}
