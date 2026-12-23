import AppKit
import SwiftUI

/// An endless animation that costs the app nothing. SwiftUI's `repeatForever` re-evaluates the whole
/// open notch for every frame (a full core for one 14 pt spinner); Core Animation runs in the window server.
struct LoopingLayer: NSViewRepresentable {
    enum Loop: Equatable {
        /// An arc turning clockwise.
        case spin(lineWidth: CGFloat)
        /// A ring growing and fading out.
        case sonar(lineWidth: CGFloat)
        /// A soft disc slowly swelling and brightening.
        case breathe
        /// A dot swelling and shrinking, with a halo in Standard.
        case pulse(halo: Bool)
    }

    let loop: Loop
    let color: Color
    var isRunning = true

    func makeNSView(context: Context) -> LoopingLayerView { LoopingLayerView() }

    func updateNSView(_ view: LoopingLayerView, context: Context) {
        view.show(loop, color: NSColor(color).cgColor, isRunning: isRunning)
    }
}

final class LoopingLayerView: NSView {
    private let shape = CAShapeLayer()
    private var loop: LoopingLayer.Loop?
    private var isRunning = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        shape.fillColor = nil
        shape.lineCap = .round
        shape.shadowOffset = .zero
        layer?.addSublayer(shape)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { nil }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func show(_ loop: LoopingLayer.Loop, color: CGColor, isRunning: Bool) {
        shape.shadowColor = color
        switch loop {
        case .spin, .sonar: shape.strokeColor = color
        case .breathe: shape.shadowOpacity = 1
        case .pulse(let halo):
            shape.fillColor = color
            shape.shadowRadius = 1
            shape.shadowOpacity = halo ? 0.25 : 0
        }
        guard loop != self.loop || isRunning != self.isRunning else { return }
        self.loop = loop
        self.isRunning = isRunning
        needsLayout = true
        restart()
    }

    override func layout() {
        super.layout()
        guard let loop else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        shape.bounds = CGRect(origin: .zero, size: bounds.size)
        shape.position = CGPoint(x: bounds.midX, y: bounds.midY)
        let center = CGPoint(x: bounds.width / 2, y: bounds.height / 2), radius = min(bounds.width, bounds.height) / 2
        let path = CGMutablePath()
        switch loop {
        case .spin(let width):
            shape.lineWidth = width
            path.addArc(center: center, radius: radius, startAngle: 0, endAngle: -.pi * 2 * 0.28, clockwise: true)
        case .sonar(let width):
            shape.lineWidth = width
            path.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        case .breathe:
            // Only the blurred shadow of the disc shows, so the glow has no hard edge.
            shape.shadowRadius = 8
            shape.shadowPath = CGPath(ellipseIn: shape.bounds, transform: nil)
        case .pulse:
            path.addEllipse(in: shape.bounds)
        }
        shape.path = path
        CATransaction.commit()
    }

    /// A layer drops its animations when it leaves a window.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil { restart() }
    }

    private func restart() {
        shape.removeAllAnimations()
        guard isRunning, let loop else { return }
        switch loop {
        case .spin:
            add("transform.rotation.z", from: 0, to: -Double.pi * 2, duration: 0.95, timing: .linear)
        case .sonar:
            shape.opacity = 0
            add("transform.scale", from: 0.45, to: 1.25, duration: 1.8, timing: .easeOut)
            add("opacity", from: 0.85, to: 0, duration: 1.8, timing: .easeOut)
        case .breathe:
            add("transform.scale", from: 0.96, to: 1.12, duration: 2.2, timing: .easeInEaseOut, reverses: true)
            add("opacity", from: 0.16, to: 0.34, duration: 2.2, timing: .easeInEaseOut, reverses: true)
        case .pulse(let halo):
            add("transform.scale", from: 1, to: 1.24, duration: 1.4, timing: .easeInEaseOut, reverses: true)
            guard halo else { return }
            add("shadowRadius", from: 1, to: 5, duration: 1.4, timing: .easeInEaseOut, reverses: true)
            add("shadowOpacity", from: 0.25, to: 0.85, duration: 1.4, timing: .easeInEaseOut, reverses: true)
        }
    }

    private func add(_ key: String, from: Double, to: Double, duration: Double, timing: CAMediaTimingFunctionName, reverses: Bool = false) {
        let animation = CABasicAnimation(keyPath: key)
        animation.fromValue = from
        animation.toValue = to
        animation.duration = duration
        animation.autoreverses = reverses
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        animation.timingFunction = CAMediaTimingFunction(name: timing)
        shape.add(animation, forKey: key)
    }
}

/// Four music bars. Same wave and the same eight steps a second as always, but stepped by Core Animation.
struct EqualizerLayer: NSViewRepresentable {
    enum Mode: Equatable { case paused, still, playing }

    let mode: Mode
    let color: Color
    let radius: CGFloat

    func makeNSView(context: Context) -> EqualizerLayerView { EqualizerLayerView() }

    func updateNSView(_ view: EqualizerLayerView, context: Context) {
        view.show(mode, color: NSColor(color).cgColor, radius: radius)
    }
}

final class EqualizerLayerView: NSView {
    private static let period = Double.pi / 4.2
    private static let steps = 6
    private let bars = (0..<4).map { _ in CALayer() }
    private var mode: EqualizerLayer.Mode?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        for (index, bar) in bars.enumerated() {
            bar.cornerCurve = .continuous
            bar.bounds = CGRect(x: 0, y: 0, width: 2.5, height: 4)
            bar.position = CGPoint(x: 1.25 + Double(index) * 5, y: 7)
            layer?.addSublayer(bar)
        }
    }

    @available(*, unavailable) required init?(coder: NSCoder) { nil }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    static func height(bar: Int, step: Int) -> Double {
        5 + 8 * abs(sin(Double(step) / Double(steps) * .pi + Double(bar) * 0.9))
    }

    func show(_ mode: EqualizerLayer.Mode, color: CGColor, radius: CGFloat) {
        for bar in bars {
            bar.backgroundColor = color
            bar.cornerRadius = radius
        }
        guard mode != self.mode else { return }
        self.mode = mode
        restart()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil { restart() }
    }

    private func restart() {
        for (index, bar) in bars.enumerated() {
            bar.removeAllAnimations()
            bar.bounds.size.height = mode == .paused ? 4 : Self.height(bar: index, step: 1)
            guard mode == .playing else { continue }
            let beat = CAKeyframeAnimation(keyPath: "bounds.size.height")
            beat.values = (0..<Self.steps).map { Self.height(bar: index, step: $0) }
            beat.keyTimes = (0...Self.steps).map { NSNumber(value: Double($0) / Double(Self.steps)) }
            beat.calculationMode = .discrete
            beat.duration = Self.period
            beat.repeatCount = .infinity
            beat.isRemovedOnCompletion = false
            bar.add(beat, forKey: "beat")
        }
    }
}

/// Three dots taking turns, 0.32 s each.
struct DotsLayer: NSViewRepresentable {
    let color: Color
    let isRunning: Bool

    func makeNSView(context: Context) -> DotsLayerView { DotsLayerView() }

    func updateNSView(_ view: DotsLayerView, context: Context) {
        view.show(color: NSColor(color).cgColor, isRunning: isRunning)
    }
}

final class DotsLayerView: NSView {
    private let dots = (0..<3).map { _ in CALayer() }
    private var isRunning = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        for (index, dot) in dots.enumerated() {
            dot.frame = CGRect(x: Double(index) * 5.5, y: 5, width: 3, height: 3)
            dot.cornerRadius = 1.5
            dot.opacity = index == 0 ? 1 : 0.28
            layer?.addSublayer(dot)
        }
    }

    @available(*, unavailable) required init?(coder: NSCoder) { nil }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func show(color: CGColor, isRunning: Bool) {
        for dot in dots { dot.backgroundColor = color }
        guard isRunning != self.isRunning else { return }
        self.isRunning = isRunning
        restart()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil { restart() }
    }

    private func restart() {
        for (index, dot) in dots.enumerated() {
            dot.removeAllAnimations()
            guard isRunning else { continue }
            for (key, on, off) in [("opacity", 1.0, 0.28), ("transform.scale", 1.15, 0.85)] {
                // Each third: ease to the new state in 0.24 s, then hold.
                var values: [Double] = [], times: [NSNumber] = []
                for step in 0..<3 {
                    let before = (step + 2) % 3 == index ? on : off, now = step == index ? on : off
                    values += [before, now, now]
                    times += [0, 0.75, 1].map { NSNumber(value: (Double(step) + $0) / 3) }
                }
                let turn = CAKeyframeAnimation(keyPath: key)
                turn.values = values
                turn.keyTimes = times
                turn.duration = 0.96
                turn.repeatCount = .infinity
                turn.isRemovedOnCompletion = false
                dot.add(turn, forKey: key)
            }
        }
    }
}
