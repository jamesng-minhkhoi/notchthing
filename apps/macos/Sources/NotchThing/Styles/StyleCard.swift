import SwiftUI

/// The surface behind one card. A photo is cut from the same picture for every card in the
/// `StyleCard.space` coordinate space, so the cards read as windows onto one scene.
struct StyleCardBackground: View {
    let style: NotchStyle
    var isHovered = false
    /// Gallery thumbnails are too small for the style's own corners.
    var radius: CGFloat?

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius ?? style.radius, style: .continuous)
        surface
            .overlay { if isHovered { style.wash(0.05) } }
            .clipShape(shape)
            .overlay { edge(shape) }
            .accessibilityHidden(true)
    }

    @ViewBuilder private var surface: some View {
        let card = style.base?.card.color ?? .black
        switch style.finish {
        case .plain where style.segmented && style.isLight:
            Rectangle().fill(card.shadow(.inner(color: .black.opacity(0.35), radius: 2.5, y: 2)))
        case .plain: card
        case .brushed: card.overlay { StyleTexture.brushed.resizable(resizingMode: .tile) }
        case .dots: card.overlay { StyleTexture.dots.resizable(resizingMode: .tile).foregroundStyle(style.ink) }
        case .photo: photo
        }
    }

    private var photo: some View {
        GeometryReader { geo in
            if let image = style.photo?.cgImage {
                let stage = geo.bounds(of: .named(StyleCard.space)) ?? CGRect(origin: .zero, size: geo.size)
                Image(decorative: image, scale: 1)
                    .resizable()
                    .scaledToFill()
                    .frame(width: stage.width, height: stage.height)
                    .clipped()
                    .offset(x: stage.minX, y: stage.minY)
            }
        }
    }

    @ViewBuilder private func edge(_ shape: RoundedRectangle) -> some View {
        if style.segmented {
            shape.strokeBorder(style.isLight ? Color.black.opacity(0.10) : Color.white.opacity(0.06), lineWidth: 1)
        } else {
            // Light catches the top edge only.
            shape.strokeBorder(
                LinearGradient(colors: [.white.opacity(style.isLight ? 0.9 : 0.22), .white.opacity(0.05)], startPoint: .top, endPoint: .center),
                lineWidth: 0.75
            )
        }
    }
}

enum StyleCard {
    static let space = "nt.style.stage"
}

/// Tiny repeating tiles, drawn once. Animating or redrawing a texture per card would cost real CPU.
private enum StyleTexture {
    static let brushed = tile(width: 4, height: 1) { context in
        for (column, color) in [(0, CGColor(gray: 1, alpha: 0.035)), (1, CGColor(gray: 0, alpha: 0.05))] {
            context.setFillColor(color)
            context.fill(CGRect(x: column, y: 0, width: 1, height: 1))
        }
    }

    static let dots = tile(width: 4, height: 4) { context in
        context.setFillColor(CGColor(gray: 1, alpha: 0.10))
        context.fillEllipse(in: CGRect(x: 1.2, y: 1.2, width: 1.6, height: 1.6))
    }.renderingMode(.template)

    private static func tile(width: Int, height: Int, draw: (CGContext) -> Void) -> Image {
        let scale = 2
        guard let context = CGContext(
            data: nil, width: width * scale, height: height * scale, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return Image(size: CGSize(width: 1, height: 1)) { _ in } }
        context.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
        draw(context)
        guard let image = context.makeImage() else { return Image(size: CGSize(width: 1, height: 1)) { _ in } }
        return Image(decorative: image, scale: CGFloat(scale))
    }
}

extension View {
    /// Hands the style to everything inside a card. Standard passes through untouched.
    @ViewBuilder func styledContent(_ style: NotchStyle) -> some View {
        if style.isStandard {
            self
        } else {
            environment(\.notchStyle, style)
                .environment(\.colorScheme, style.isLight ? .light : .dark)
                .fontDesign(style.monospaced ? .monospaced : nil)
                .foregroundStyle(style.ink)
                .tint(style.accent)
        }
    }

    /// Puts an opened page on one styled card. The card grows into the shell's own margins, so the page
    /// keeps the width it has in Standard.
    @ViewBuilder func styledPage(_ style: NotchStyle) -> some View {
        if style.isStandard {
            self
        } else {
            styledContent(style)
                .padding(12)
                .background { StyleCardBackground(style: style) }
                .coordinateSpace(.named(StyleCard.space))
                .padding(.horizontal, -12)
                .padding(.bottom, -8)
        }
    }

    /// Covers become part of a one-ink display instead of sitting on it in full color.
    @ViewBuilder func styledCover(_ style: NotchStyle) -> some View {
        if style.oneInk, let base = style.base {
            grayscale(1).contrast(1.2).colorMultiply(style.isLight ? base.card.color : base.ink.color)
        } else {
            self
        }
    }
}

/// A horizontal gauge: a smooth capsule, or the 20 segments of an old display.
struct StyleGaugeBar: View {
    @Environment(\.notchStyle) private var style
    let fraction: Double
    let fill: Color
    let track: Color

    var body: some View {
        if style.segmented {
            Canvas { context, size in
                let count = max(8, Int(size.width / 8)), gap = 2.0
                let width = (size.width - gap * Double(count - 1)) / Double(count)
                let lit = Int((min(1, max(0, fraction)) * Double(count)).rounded(.up))
                for index in 0..<count {
                    let rect = CGRect(x: Double(index) * (width + gap), y: 0, width: width, height: size.height)
                    context.fill(Path(rect), with: .color(index < lit ? fill : track))
                }
            }
        } else {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(track)
                    Capsule().fill(fill).frame(width: geo.size.width * min(1, max(0, fraction)))
                }
            }
        }
    }
}
