import CoreGraphics
import Foundation
import SwiftUI

/// Static film grain for the Settings and onboarding wallpaper, matching the website's scene
/// photos: monochrome, ±5.5/255 standard deviation, 1 pt cells, never animated.
/// Additive on purpose: one tile lightens (`plusLighter`), one darkens (`plusDarker`), so every
/// channel moves by the same amount. An overlay blend scales grain by each channel's brightness
/// and reads as coloured speckle on the blue wallpaper.
struct SettingsGrain: View {
    static let tileSize = 256
    static let sigma = 5.5

    private static let tiles = makeTiles(size: tileSize, sigma: sigma, seed: 2026)

    var body: some View {
        ZStack {
            tile(Self.tiles.light).blendMode(.plusLighter)
            tile(Self.tiles.dark).blendMode(.plusDarker)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder private func tile(_ image: CGImage?) -> some View {
        if let image {
            Image(decorative: image, scale: 1).resizable(resizingMode: .tile)
        }
    }

    /// `light` holds the positive noise over black; `dark` holds 1 − |negative noise| over white,
    /// which `plusDarker` (s + d − 1) turns into an exact subtraction.
    static func makeTiles(size: Int, sigma: Double, seed: UInt64) -> (light: CGImage?, dark: CGImage?) {
        var rng = SeededGenerator(seed: seed)
        var light = [UInt8](repeating: 0, count: size * size * 4)
        var dark = [UInt8](repeating: 255, count: size * size * 4)
        for i in 0..<(size * size) {
            let noise = rng.nextGaussian() * sigma
            let level = UInt8(min(255, abs(noise).rounded()))
            for c in 0..<3 {
                if noise > 0 { light[i * 4 + c] = level } else { dark[i * 4 + c] = 255 - level }
            }
        }
        return (image(light, size), image(dark, size))
    }

    private static func image(_ pixels: [UInt8], _ size: Int) -> CGImage? {
        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        return CGImage(
            width: size, height: size, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: size * 4,
            space: space, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent
        )
    }
}

/// SplitMix64: a fixed seed gives the same grain on every launch.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// Box–Muller standard normal.
    mutating func nextGaussian() -> Double {
        let u1 = max(Double.leastNonzeroMagnitude, Double.random(in: 0..<1, using: &self))
        let u2 = Double.random(in: 0..<1, using: &self)
        return (-2 * log(u1)).squareRoot() * cos(2 * .pi * u2)
    }
}
