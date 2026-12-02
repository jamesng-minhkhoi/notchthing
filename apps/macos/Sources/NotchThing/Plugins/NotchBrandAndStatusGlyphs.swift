import SwiftUI

/// Crisp monochrome vector brand marks (`brand:<name>` or `brand:tile:<name>` for Option 2 frosted tile).
/// Zero rainbow tinting — pure monochrome Retina vectors rendered via SwiftUI Canvas.
struct NotchBrandGlyph: View {
    let token: String
    let tint: Color
    let size: CGFloat

    private var isTiled: Bool { token.hasPrefix("brand:tile:") }
    private var brandName: String {
        token
            .replacingOccurrences(of: "brand:tile:", with: "")
            .replacingOccurrences(of: "brand:", with: "")
            .lowercased()
    }

    var body: some View {
        let icon = Canvas { ctx, canvasSize in
            let s = min(canvasSize.width, canvasSize.height) / 24.0
            ctx.scaleBy(x: s, y: s)
            drawMark(in: &ctx)
        }
        .frame(width: size, height: size)

        if isTiled {
            icon
                .frame(width: size + 7, height: size + 7)
                .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 5.5, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 5.5, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.09), lineWidth: 0.5)
                )
        } else {
            icon
        }
    }

    private func drawMark(in ctx: inout GraphicsContext) {
        let stroke = GraphicsContext.Shading.color(tint)
        switch brandName {
        case "antigravity":
            var tri = Path()
            tri.move(to: CGPoint(x: 12, y: 3.5))
            tri.addLine(to: CGPoint(x: 5.5, y: 19.5))
            tri.addLine(to: CGPoint(x: 8.7, y: 19.5))
            tri.addLine(to: CGPoint(x: 10.3, y: 15.7))
            tri.addLine(to: CGPoint(x: 13.7, y: 15.7))
            tri.addLine(to: CGPoint(x: 15.3, y: 19.5))
            tri.addLine(to: CGPoint(x: 18.5, y: 19.5))
            tri.closeSubpath()
            ctx.fill(tri, with: stroke)
            let orbit = Path(ellipseIn: CGRect(x: 3.2, y: 11.2, width: 17.6, height: 5.6))
            ctx.stroke(orbit, with: .color(tint.opacity(0.55)), lineWidth: 1.5)

        case "cursor":
            var hex = Path()
            hex.move(to: CGPoint(x: 12, y: 3))
            hex.addLine(to: CGPoint(x: 20, y: 7.5))
            hex.addLine(to: CGPoint(x: 20, y: 16.5))
            hex.addLine(to: CGPoint(x: 12, y: 21))
            hex.addLine(to: CGPoint(x: 4, y: 16.5))
            hex.addLine(to: CGPoint(x: 4, y: 7.5))
            hex.closeSubpath()
            ctx.stroke(hex, with: stroke, style: StrokeStyle(lineWidth: 1.6, lineJoin: .round))
            var arrow = Path()
            arrow.move(to: CGPoint(x: 8.5, y: 8))
            arrow.addLine(to: CGPoint(x: 16.5, y: 12))
            arrow.addLine(to: CGPoint(x: 11.5, y: 13.2))
            arrow.addLine(to: CGPoint(x: 9.8, y: 17.5))
            arrow.closeSubpath()
            ctx.fill(arrow, with: stroke)

        case "claude":
            let rays: [(CGPoint, CGPoint)] = [
                (CGPoint(x: 12, y: 3.5), CGPoint(x: 12, y: 20.5)),
                (CGPoint(x: 3.5, y: 12), CGPoint(x: 20.5, y: 12)),
                (CGPoint(x: 6, y: 6), CGPoint(x: 18, y: 18)),
                (CGPoint(x: 18, y: 6), CGPoint(x: 6, y: 18))
            ]
            for (a, b) in rays {
                var p = Path(); p.move(to: a); p.addLine(to: b)
                ctx.stroke(p, with: stroke, style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: 10, y: 10, width: 4, height: 4)), with: stroke)

        case "codex":
            var hex = Path()
            let pts: [CGPoint] = [
                CGPoint(x: 12, y: 3.2), CGPoint(x: 19.6, y: 7.6), CGPoint(x: 19.6, y: 16.4),
                CGPoint(x: 12, y: 20.8), CGPoint(x: 4.4, y: 16.4), CGPoint(x: 4.4, y: 7.6)
            ]
            hex.addLines(pts); hex.closeSubpath()
            ctx.stroke(hex, with: stroke, style: StrokeStyle(lineWidth: 1.8, lineJoin: .round))
            ctx.stroke(Path(ellipseIn: CGRect(x: 9.2, y: 9.2, width: 5.6, height: 5.6)), with: stroke, lineWidth: 1.6)

        case "opencode":
            let box = Path(roundedRect: CGRect(x: 3.2, y: 4.2, width: 17.6, height: 15.6), cornerRadius: 3.8)
            ctx.stroke(box, with: stroke, lineWidth: 1.7)
            var chev = Path()
            chev.move(to: CGPoint(x: 8, y: 9.5))
            chev.addLine(to: CGPoint(x: 11, y: 12))
            chev.addLine(to: CGPoint(x: 8, y: 14.5))
            chev.move(to: CGPoint(x: 13, y: 14.5))
            chev.addLine(to: CGPoint(x: 16.2, y: 14.5))
            ctx.stroke(chev, with: stroke, style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))

        case "pi":
            var pi = Path()
            pi.move(to: CGPoint(x: 5, y: 7.5)); pi.addLine(to: CGPoint(x: 19, y: 7.5))
            pi.move(to: CGPoint(x: 9.5, y: 7.5)); pi.addLine(to: CGPoint(x: 9.5, y: 17.8))
            pi.move(to: CGPoint(x: 15, y: 7.5)); pi.addLine(to: CGPoint(x: 15, y: 16.5))
            pi.addQuadCurve(to: CGPoint(x: 17.4, y: 18.5), control: CGPoint(x: 15.2, y: 18.5))
            ctx.stroke(pi, with: stroke, style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round))

        default:
            var star = Path()
            star.move(to: CGPoint(x: 12, y: 3.5))
            star.addQuadCurve(to: CGPoint(x: 20.5, y: 12), control: CGPoint(x: 12, y: 12))
            star.addQuadCurve(to: CGPoint(x: 12, y: 20.5), control: CGPoint(x: 12, y: 12))
            star.addQuadCurve(to: CGPoint(x: 3.5, y: 12), control: CGPoint(x: 12, y: 12))
            star.addQuadCurve(to: CGPoint(x: 12, y: 3.5), control: CGPoint(x: 12, y: 12))
            ctx.fill(star, with: stroke)
        }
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

    private var animateContinuously: Bool {
        !MagnetiteMotion.reduceMotion && statusSignalStyle == "alive"
    }

    var body: some View {
        switch token {
        case "status:orbit":
            ZStack {
                Circle().stroke(Color.white.opacity(0.12), lineWidth: 1.5)
                Circle()
                    .trim(from: 0, to: 0.28)
                    .stroke(Color.white.opacity(0.90), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
                    .rotationEffect(.degrees(angle))
            }
            .frame(width: 13, height: 13)
            .onAppear {
                guard animateContinuously else { return }
                withAnimation(.linear(duration: 1.05).repeatForever(autoreverses: false)) {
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
            Image(systemName: "checkmark")
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255).opacity(0.85))
                .frame(width: 14, height: 14)

        default: // status:check_muted
            Image(systemName: "checkmark")
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.32))
                .frame(width: 14, height: 14)
        }
    }
}
