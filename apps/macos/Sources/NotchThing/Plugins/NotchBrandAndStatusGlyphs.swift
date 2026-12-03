import SwiftUI

/// Official bare brand-tinted vector marks (`brand:<name>`) rendered via SwiftUI Canvas.
/// Active sessions render at full brand vibrancy; muted/idle sessions soften gracefully.
struct NotchBrandGlyph: View {
    let token: String
    let tint: Color
    let size: CGFloat

    private var brandName: String {
        token
            .replacingOccurrences(of: "brand:tile:", with: "")
            .replacingOccurrences(of: "brand:", with: "")
            .lowercased()
    }

    private var isMuted: Bool {
        tint == MagnetiteColor.textMuted
    }

    var body: some View {
        Canvas { ctx, canvasSize in
            let s = min(canvasSize.width, canvasSize.height) / 24.0
            ctx.scaleBy(x: s, y: s)
            drawMark(in: &ctx)
        }
        .frame(width: size, height: size)
        .opacity(isMuted ? 0.45 : 1.0)
        .animation(.easeOut(duration: 0.28), value: isMuted)
    }

    private func drawMark(in ctx: inout GraphicsContext) {
        switch brandName {
        case "antigravity":
            drawAntigravity(in: &ctx)
        case "claude":
            drawClaude(in: &ctx)
        case "codex":
            drawCodex(in: &ctx)
        case "cursor":
            drawCursor(in: &ctx)
        case "opencode":
            drawOpenCode(in: &ctx)
        case "pi":
            drawPi(in: &ctx)
        default:
            var star = Path()
            star.move(to: CGPoint(x: 12, y: 3.5))
            star.addQuadCurve(to: CGPoint(x: 20.5, y: 12), control: CGPoint(x: 12, y: 12))
            star.addQuadCurve(to: CGPoint(x: 12, y: 20.5), control: CGPoint(x: 12, y: 12))
            star.addQuadCurve(to: CGPoint(x: 3.5, y: 12), control: CGPoint(x: 12, y: 12))
            star.addQuadCurve(to: CGPoint(x: 12, y: 3.5), control: CGPoint(x: 12, y: 12))
            ctx.fill(star, with: .color(tint))
        }
    }

    /// Official Google Antigravity levitating arch silhouette — major Google Blue (#3186FF)
    /// across legs & center arch with green upper-left, yellow apex-left, and coral-red top-right.
    private func drawAntigravity(in ctx: inout GraphicsContext) {
        let arch = antigravityPath()
        let blue = Color(red: 49 / 255, green: 134 / 255, blue: 1.0)
        let green = Color(red: 52 / 255, green: 168 / 255, blue: 83 / 255)
        let yellow = Color(red: 251 / 255, green: 192 / 255, blue: 45 / 255)
        let red = Color(red: 250 / 255, green: 82 / 255, blue: 70 / 255)

        ctx.fill(arch, with: .color(blue))
        ctx.fill(
            arch,
            with: .radialGradient(
                Gradient(colors: [green.opacity(0.9), green.opacity(0)]),
                center: CGPoint(x: 7.7, y: 8.2),
                startRadius: 0,
                endRadius: 6.4
            )
        )
        ctx.fill(
            arch,
            with: .radialGradient(
                Gradient(colors: [yellow, yellow.opacity(0.75), yellow.opacity(0)]),
                center: CGPoint(x: 10.1, y: 3.0),
                startRadius: 0,
                endRadius: 6.8
            )
        )
        ctx.fill(
            arch,
            with: .radialGradient(
                Gradient(colors: [red, red.opacity(0.72), red.opacity(0)]),
                center: CGPoint(x: 16.0, y: 4.5),
                startRadius: 0,
                endRadius: 9.8
            )
        )
    }

    private func antigravityPath() -> Path {
        // Scaled from official antigravity.google viewBox (16 20 148 140) into 24x24
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: (x - 16.0) / 148.0 * 21.0 + 1.5, y: (y - 20.0) / 140.0 * 20.0 + 2.0)
        }
        var p = Path()
        p.move(to: pt(144.248, 149.062))
        p.addCurve(to: pt(152.685, 140.625), control1: pt(151.748, 154.688), control2: pt(162.998, 150.938))
        p.addCurve(to: pt(89.8727, 28.125), control1: pt(121.748, 110.625), control2: pt(128.31, 28.125))
        p.addCurve(to: pt(27.0602, 140.625), control1: pt(51.4352, 28.125), control2: pt(57.9977, 110.625))
        p.addCurve(to: pt(35.4977, 149.062), control1: pt(15.8102, 151.875), control2: pt(27.9977, 154.688))
        p.addCurve(to: pt(89.8727, 94.6875), control1: pt(64.5602, 129.375), control2: pt(62.6852, 94.6875))
        p.addCurve(to: pt(144.248, 149.062), control1: pt(117.06, 94.6875), control2: pt(115.185, 129.375))
        p.closeSubpath()
        return p
    }

    /// Anthropic Claude 12-ray starburst in warm terracotta (#D97757).
    private func drawClaude(in ctx: inout GraphicsContext) {
        let coral = Color(red: 217 / 255, green: 119 / 255, blue: 87 / 255)
        let angles: [Double] = [0, 28, 60, 92, 120, 150, 180, 208, 240, 272, 300, 330]
        for (idx, deg) in angles.enumerated() {
            let rad = deg * .pi / 180.0
            let len: CGFloat = idx.isMultiple(of: 2) ? 9.2 : 7.6
            var ray = Path()
            ray.move(to: CGPoint(x: 12, y: 12))
            ray.addLine(to: CGPoint(x: 12 + cos(rad) * len, y: 12 + sin(rad) * len))
            ctx.stroke(ray, with: .color(coral), style: StrokeStyle(lineWidth: 1.75, lineCap: .round))
        }
        ctx.fill(Path(ellipseIn: CGRect(x: 9.8, y: 9.8, width: 4.4, height: 4.4)), with: .color(coral))
    }

    /// OpenAI Codex iconic 6-petal interwoven blossom knot in crisp dark-mode white (#F5F5F7).
    private func drawCodex(in ctx: inout GraphicsContext) {
        let white = Color(red: 245 / 255, green: 245 / 255, blue: 247 / 255)
        let center = CGPoint(x: 12, y: 12)
        for idx in 0..<6 {
            let a = Double(idx) * (.pi / 3.0)
            let nextA = a + (.pi / 3.0)
            let rInner: CGFloat = 3.2
            let rOuter: CGFloat = 8.4
            let p0 = CGPoint(x: center.x + cos(a) * rInner, y: center.y + sin(a) * rInner)
            let p1 = CGPoint(x: center.x + cos(a - 0.15) * rOuter, y: center.y + sin(a - 0.15) * rOuter)
            let c1 = CGPoint(x: center.x + cos(a + 0.35) * (rOuter + 2.8), y: center.y + sin(a + 0.35) * (rOuter + 2.8))
            let c2 = CGPoint(x: center.x + cos(nextA + 0.1) * (rOuter + 2.2), y: center.y + sin(nextA + 0.1) * (rOuter + 2.2))
            let p2 = CGPoint(x: center.x + cos(nextA + 0.15) * (rOuter - 1.2), y: center.y + sin(nextA + 0.15) * (rOuter - 1.2))
            var petal = Path()
            petal.move(to: p0)
            petal.addLine(to: p1)
            petal.addCurve(to: p2, control1: c1, control2: c2)
            ctx.stroke(petal, with: .color(white), style: StrokeStyle(lineWidth: 1.75, lineCap: .round, lineJoin: .round))
        }
    }

    /// Cursor 3D faceted isometric cube.
    private func drawCursor(in ctx: inout GraphicsContext) {
        var leftFace = Path()
        leftFace.addLines([CGPoint(x: 12, y: 2), CGPoint(x: 21, y: 7.2), CGPoint(x: 21, y: 16.8), CGPoint(x: 12, y: 22), CGPoint(x: 3, y: 16.8), CGPoint(x: 3, y: 7.2)])
        leftFace.closeSubpath()
        ctx.fill(leftFace, with: .color(Color(red: 82 / 255, green: 82 / 255, blue: 91 / 255)))

        var topFace = Path()
        topFace.addLines([CGPoint(x: 12, y: 2), CGPoint(x: 21, y: 7.2), CGPoint(x: 12, y: 12.4), CGPoint(x: 3, y: 7.2)])
        topFace.closeSubpath()
        ctx.fill(topFace, with: .color(Color(red: 244 / 255, green: 244 / 255, blue: 245 / 255)))

        var rightFace = Path()
        rightFace.addLines([CGPoint(x: 21, y: 7.2), CGPoint(x: 21, y: 16.8), CGPoint(x: 12, y: 22), CGPoint(x: 12, y: 12.4)])
        rightFace.closeSubpath()
        ctx.fill(rightFace, with: .color(Color(red: 161 / 255, green: 161 / 255, blue: 170 / 255)))

        var wedge = Path()
        wedge.addLines([CGPoint(x: 12, y: 12.4), CGPoint(x: 21, y: 7.2), CGPoint(x: 14.2, y: 15.8), CGPoint(x: 12, y: 22)])
        wedge.closeSubpath()
        ctx.fill(wedge, with: .color(.white))
    }

    /// OpenCode official geometric tall block O with shaded inner lower counter.
    private func drawOpenCode(in ctx: inout GraphicsContext) {
        let outer = Path(CGRect(x: 4.5, y: 3.5, width: 15, height: 17))
        let inner = Path(CGRect(x: 8.5, y: 7.5, width: 7, height: 9))
        var frame = outer
        frame.addPath(inner)
        ctx.fill(frame, with: .color(Color(red: 229 / 255, green: 229 / 255, blue: 234 / 255)), style: FillStyle(eoFill: true))
        ctx.fill(Path(CGRect(x: 8.5, y: 12, width: 7, height: 4.5)), with: .color(Color(red: 113 / 255, green: 113 / 255, blue: 122 / 255)))
    }

    /// Pi geometric mark in emerald (#34D399).
    private func drawPi(in ctx: inout GraphicsContext) {
        let emerald = Color(red: 52 / 255, green: 211 / 255, blue: 153 / 255)
        var pi = Path()
        pi.move(to: CGPoint(x: 5, y: 7.5)); pi.addLine(to: CGPoint(x: 19, y: 7.5))
        pi.move(to: CGPoint(x: 9.5, y: 7.5)); pi.addLine(to: CGPoint(x: 9.5, y: 18))
        pi.move(to: CGPoint(x: 15, y: 7.5)); pi.addLine(to: CGPoint(x: 15, y: 16.5))
        pi.addQuadCurve(to: CGPoint(x: 17.4, y: 18.5), control: CGPoint(x: 15.2, y: 18.5))
        ctx.stroke(pi, with: .color(emerald), style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round))
    }
}

/// Curated animated status glyphs (`status:orbit`, `status:dots`, `status:sonar`, `status:check`, `status:check_muted`).
struct NotchStatusGlyph: View {
    let token: String
    let tint: Color

    @AppStorage(NotchSettingsKey.statusSignalStyle) private var statusSignalStyle = NotchSettingsDefaults.statusSignalStyle
    @State private var angle: Double = 0
    @State private var sonarPhase = false
    @State private var dotStep = 0
    @State private var checkHalo: CGFloat = 0

    private var animateContinuously: Bool {
        !MagnetiteMotion.reduceMotion && statusSignalStyle != "mono"
    }

    var body: some View {
        switch token {
        case "status:orbit":
            ZStack {
                Circle().stroke(Color.white.opacity(0.14), lineWidth: 1.5)
                Circle()
                    .trim(from: 0, to: 0.28)
                    .stroke(Color.white.opacity(0.92), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
                    .rotationEffect(.degrees(angle))
            }
            .frame(width: 14, height: 14)
            .onAppear {
                guard animateContinuously else { return }
                withAnimation(.linear(duration: 0.95).repeatForever(autoreverses: false)) {
                    angle = 360
                }
            }

        case "status:dots":
            HStack(spacing: 2.5) {
                ForEach(0..<3, id: \.self) { idx in
                    Circle()
                        .fill(Color.white)
                        .frame(width: 3, height: 3)
                        .opacity(dotStep == idx ? 1.0 : 0.28)
                        .scaleEffect(dotStep == idx ? 1.15 : 0.85)
                }
            }
            .frame(height: 13)
            .task(id: statusSignalStyle) {
                guard animateContinuously else { return }
                while !Task.isCancelled {
                    try? await Task.sleep(for: .milliseconds(320))
                    withAnimation(.easeInOut(duration: 0.24)) {
                        dotStep = (dotStep + 1) % 3
                    }
                }
            }

        case "status:sonar":
            let amber = Color(red: 1.0, green: 159 / 255, blue: 10 / 255)
            ZStack {
                if animateContinuously {
                    Circle()
                        .stroke(amber, lineWidth: 1.2)
                        .frame(width: 13, height: 13)
                        .scaleEffect(sonarPhase ? 1.25 : 0.45)
                        .opacity(sonarPhase ? 0.0 : 0.85)
                }
                Circle()
                    .fill(amber)
                    .frame(width: 5.5, height: 5.5)
            }
            .frame(width: 14, height: 14)
            .onAppear {
                guard animateContinuously else { return }
                withAnimation(.easeOut(duration: 1.8).repeatForever(autoreverses: false)) {
                    sonarPhase = true
                }
            }

        case "status:check":
            let green = Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255)
            ZStack {
                if checkHalo > 0 {
                    Circle()
                        .strokeBorder(green.opacity(max(0, 1 - checkHalo) * 0.85), lineWidth: 1.4)
                        .frame(width: 14 + checkHalo * 12, height: 14 + checkHalo * 12)
                }
                Image(systemName: "checkmark")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(green.opacity(0.9))
            }
            .frame(width: 14, height: 14)
            .onAppear {
                guard !MagnetiteMotion.reduceMotion else { return }
                checkHalo = 0.01
                withAnimation(.easeOut(duration: 0.5)) { checkHalo = 1.0 }
            }

        default: // status:check_muted
            Image(systemName: "checkmark")
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.32))
                .frame(width: 14, height: 14)
        }
    }
}
