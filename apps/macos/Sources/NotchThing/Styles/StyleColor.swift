import SwiftUI

/// An sRGB color a style file can hold (`"#RRGGBB"`), with the contrast maths styles are checked against.
struct StyleColor: Equatable, Hashable, Sendable {
    let red: Double
    let green: Double
    let blue: Double

    static let white = StyleColor(red: 1, green: 1, blue: 1)
    static let nearBlack = StyleColor(red: 17 / 255, green: 17 / 255, blue: 17 / 255)

    init(red: Double, green: Double, blue: Double) {
        self.red = min(1, max(0, red))
        self.green = min(1, max(0, green))
        self.blue = min(1, max(0, blue))
    }

    init?(hex: String) {
        let digits = hex.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "")
        guard digits.count == 6, let value = UInt32(digits, radix: 16) else { return nil }
        self.init(red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
    }

    init?(picked color: Color) {
        guard let srgb = NSColor(color).usingColorSpace(.sRGB) else { return nil }
        self.init(red: srgb.redComponent, green: srgb.greenComponent, blue: srgb.blueComponent)
    }

    var hex: String {
        String(format: "#%02X%02X%02X", Int((red * 255).rounded()), Int((green * 255).rounded()), Int((blue * 255).rounded()))
    }

    var color: Color { Color(.sRGB, red: red, green: green, blue: blue) }

    /// WCAG relative luminance.
    var luminance: Double {
        func linear(_ channel: Double) -> Double {
            channel <= 0.03928 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    func contrast(with other: StyleColor) -> Double {
        let (first, second) = (luminance, other.luminance)
        return (max(first, second) + 0.05) / (min(first, second) + 0.05)
    }

    /// `amount` of `other` painted over this color.
    func mixed(with other: StyleColor, _ amount: Double) -> StyleColor {
        StyleColor(
            red: red + (other.red - red) * amount,
            green: green + (other.green - green) * amount,
            blue: blue + (other.blue - blue) * amount
        )
    }

    /// This color, moved toward `ink` only as far as it takes to reach `ratio` on `background`.
    func readable(on background: StyleColor, toward ink: StyleColor, ratio: Double) -> StyleColor {
        for step in 0...20 {
            let candidate = mixed(with: ink, Double(step) / 20)
            if candidate.contrast(with: background) >= ratio { return candidate }
        }
        return ink
    }
}

extension StyleColor: Codable {
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        guard let parsed = StyleColor(hex: raw) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Expected a color like #1A2B3C")
        }
        self = parsed
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(hex)
    }
}
