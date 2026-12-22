import AppKit
import SwiftUI

/// Rolls only the characters that changed. SwiftUI's `numericText` redraws every glyph on the CPU each frame
/// and grows memory with every update; here each glyph is drawn once and Core Animation moves it.
/// The hidden `Text` keeps SwiftUI in charge of layout, baseline and accessibility.
struct RollingDigitsText: View {
    let value: String
    let font: NSFont
    let color: Color
    /// `nil` lets long values wrap; a wrapped value falls back to plain text.
    var lines: Int?

    var body: some View {
        if lines == 1 {
            rolling
        } else {
            ViewThatFits(in: .horizontal) {
                rolling.fixedSize()
                Text(value).font(Font(font)).foregroundStyle(color).lineLimit(lines)
            }
        }
    }

    private var rolling: some View {
        Text(value)
            .font(Font(font))
            .lineLimit(1)
            .opacity(0)
            .overlay { RollingDigitsLayer(value: value, font: font, color: NSColor(color)) }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(value)
    }

    /// Indices in `new` whose character differs from `old`, aligned to the right so 99 → 100 compares units with units.
    static func changedIndices(from old: [Character], to new: [Character]) -> [Int] {
        new.indices.filter { index in
            let oldIndex = old.count - new.count + index
            return !old.indices.contains(oldIndex) || old[oldIndex] != new[index]
        }
    }

    /// Direction of the roll, judged on the first number that differs (24:58 → 24:57 is falling).
    static func isRising(from old: String, to new: String) -> Bool {
        let pair = zip(numbers(in: old), numbers(in: new)).first { $0 != $1 }
        return pair.map { $1 > $0 } ?? true
    }

    private static func numbers(in text: String) -> [Double] {
        text.split { !$0.isNumber && $0 != "." }.compactMap { Double($0) }
    }
}

private struct RollingDigitsLayer: NSViewRepresentable {
    let value: String
    let font: NSFont
    let color: NSColor

    func makeNSView(context: Context) -> RollingDigitsView { RollingDigitsView() }
    func updateNSView(_ view: RollingDigitsView, context: Context) {
        view.update(value: value, font: font, color: color)
    }
}

final class RollingDigitsView: NSView {
    private var glyphLayers: [CALayer] = []
    private var shown: [Character] = []
    private var images: [Character: CGImage] = [:]
    private var widths: [Character: CGFloat] = [:]
    private var value = ""
    private var font = NSFont.systemFont(ofSize: 12)
    private var color = NSColor.white
    private var laidOutWidth: CGFloat = 0
    private var pendingRoll: (rolling: Bool, rising: Bool)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.masksToBounds = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func layout() {
        super.layout()
        if let pending = pendingRoll {
            render(rolling: pending.rolling, rising: pending.rising)
        } else if bounds.width != laidOutWidth {
            render(rolling: false, rising: true)
        } else {
            place()
        }
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        images.removeAll()
        shown = []
        render(rolling: false, rising: true)
    }

    func update(value newValue: String, font newFont: NSFont, color newColor: NSColor) {
        let restyled = newFont != font || newColor != color
        guard newValue != value || restyled else { return }
        let canRoll = !value.isEmpty && !restyled && !MagnetiteMotion.reduceMotion
            && window?.occlusionState.contains(.visible) == true
        let rising = RollingDigitsText.isRising(from: value, to: newValue)
        if restyled {
            images.removeAll()
            widths.removeAll()
            shown = []
        }
        (value, font, color) = (newValue, newFont, newColor)
        if fitted(Array(newValue)).last == "…" {
            // Wider than today's bounds: wait for layout so 9% → 10% never flashes an ellipsis.
            pendingRoll = (canRoll, rising)
            needsLayout = true
        } else {
            render(rolling: canRoll, rising: rising)
        }
    }

    private func render(rolling: Bool, rising: Bool) {
        guard bounds.width > 0 else { return }
        pendingRoll = nil
        laidOutWidth = bounds.width
        let next = fitted(Array(value))
        let changed = RollingDigitsText.changedIndices(from: shown, to: next)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        while glyphLayers.count > next.count { glyphLayers.removeLast().removeFromSuperlayer() }
        while glyphLayers.count < next.count {
            let glyph = CALayer()
            glyph.masksToBounds = true
            layer?.addSublayer(glyph)
            glyphLayers.append(glyph)
        }
        for (glyph, character) in zip(glyphLayers, next) {
            glyph.contentsScale = scale
            glyph.contents = image(for: character)
        }
        shown = next
        place()
        if rolling {
            // Rising digits enter from below; layer coordinates decide which subtype that is.
            let fromBelow = layer?.contentsAreFlipped() == true ? CATransitionSubtype.fromTop : .fromBottom
            let fromAbove = layer?.contentsAreFlipped() == true ? CATransitionSubtype.fromBottom : .fromTop
            for index in changed { glyphLayers[index].add(Self.roll(rising ? fromBelow : fromAbove), forKey: "roll") }
        }
        CATransaction.commit()
    }

    private static func roll(_ subtype: CATransitionSubtype) -> CATransition {
        let transition = CATransition()
        transition.type = .push
        transition.subtype = subtype
        transition.duration = 0.28
        transition.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.8, 0.2, 1)
        return transition
    }

    private var scale: CGFloat { window?.backingScaleFactor ?? 2 }
    private var lineHeight: CGFloat { ceil(font.ascender - font.descender) }

    private func place() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let top = ((bounds.height - lineHeight) / 2 * scale).rounded() / scale
        var x: CGFloat = 0
        for (glyph, character) in zip(glyphLayers, shown) {
            glyph.frame = CGRect(x: x, y: top, width: ceil(width(of: character)), height: lineHeight)
            x += width(of: character)
        }
        CATransaction.commit()
    }

    private func fitted(_ characters: [Character]) -> [Character] {
        let total = characters.reduce(0) { $0 + width(of: $1) }
        guard total > bounds.width + 1 else { return characters }
        var used = width(of: "…")
        let kept = characters.prefix { used += width(of: $0); return used <= bounds.width }
        return kept + ["…"]
    }

    private func width(of character: Character) -> CGFloat {
        if let cached = widths[character] { return cached }
        let measured = (String(character) as NSString).size(withAttributes: [.font: font]).width
        widths[character] = measured
        return measured
    }

    private func image(for character: Character) -> CGImage? {
        if let cached = images[character] { return cached }
        let size = CGSize(width: ceil(width(of: character)), height: lineHeight)
        guard let context = CGContext(
            data: nil, width: Int(size.width * scale), height: Int(size.height * scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.scaleBy(x: scale, y: scale)
        context.setAllowsFontSmoothing(true)
        context.setShouldSmoothFonts(true)
        let line = CTLineCreateWithAttributedString(
            NSAttributedString(string: String(character), attributes: [.font: font, .foregroundColor: color])
        )
        context.textPosition = CGPoint(x: 0, y: -font.descender)
        CTLineDraw(line, context)
        let drawn = context.makeImage()
        images[character] = drawn
        return drawn
    }
}
