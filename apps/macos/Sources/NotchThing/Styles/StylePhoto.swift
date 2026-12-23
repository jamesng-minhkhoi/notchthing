import AppKit
import ImageIO
import UniformTypeIdentifiers

/// A decoded picture a style draws with. Compared by identity, so SwiftUI never diffs pixels.
final class StyleImage {
    let cgImage: CGImage
    init(_ cgImage: CGImage) { self.cgImage = cgImage }
}

/// Photo loading for styles: bounded decode, brightest spot, and the darkening that keeps text readable.
struct StylePhoto {
    static let maxFileBytes = 30_000_000
    static let maxSourcePixels = 120_000_000

    let image: CGImage
    let brightest: StyleColor

    static func load(spec: StyleSpec, directory: URL?, maxPixels: Int) -> StylePhoto? {
        if let data = spec.photoData { return decode(data, maxPixels: maxPixels) }
        guard let name = spec.photo, isPlainFileName(name), let directory else { return nil }
        guard let data = try? Data(contentsOf: directory.appendingPathComponent(name)) else { return nil }
        return decode(data, maxPixels: maxPixels)
    }

    /// Style files may only point at a photo sitting next to them.
    static func isPlainFileName(_ name: String) -> Bool {
        !name.isEmpty && !name.contains("/") && !name.contains("\\") && !name.hasPrefix(".")
    }

    static func decode(_ data: Data, maxPixels: Int) -> StylePhoto? {
        guard data.count <= maxFileBytes, let source = CGImageSourceCreateWithData(data as CFData, nil),
              let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = info[kCGImagePropertyPixelWidth] as? Int, let height = info[kCGImagePropertyPixelHeight] as? Int,
              width > 0, height > 0, width * height <= maxSourcePixels else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return StylePhoto(image: image, brightest: brightest(in: image))
    }

    /// Drops everything but the picture (no location or camera data) and bounds its size.
    static func jpeg(from data: Data) -> Data? {
        guard let image = decode(data, maxPixels: 1600)?.image, let opaque = canvas(image.width, image.height) else { return nil }
        opaque.setFillColor(.black)
        opaque.fill(CGRect(x: 0, y: 0, width: image.width, height: image.height))
        opaque.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        guard let flat = opaque.makeImage() else { return nil }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, flat, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        return CGImageDestinationFinalize(destination) ? output as Data : nil
    }

    func darkened(by veil: Double) -> StyleImage {
        guard veil > 0, let context = Self.canvas(image.width, image.height) else { return StyleImage(image) }
        let bounds = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        context.setFillColor(.black)
        context.fill(bounds)
        context.draw(image, in: bounds)
        let shade = NotchStyle.photoShade
        context.setFillColor(CGColor(srgbRed: shade.red, green: shade.green, blue: shade.blue, alpha: veil))
        context.fill(bounds)
        return StyleImage(context.makeImage() ?? image)
    }

    /// The least darkening that keeps small text and every status color readable on the brightest spot.
    static func veil(forBrightest brightest: StyleColor) -> Double {
        let hardest = StyleColor(red: 1, green: 0.84, blue: 0.82)
        for step in stride(from: NotchStyle.minimumVeil, through: 0.9, by: 0.02) {
            let background = brightest.mixed(with: NotchStyle.photoShade, step)
            let small = background.mixed(with: .white, 0.82)
            if min(small.contrast(with: background), hardest.contrast(with: background)) >= NotchStyle.minimumTextContrast { return step }
        }
        return 0.9
    }

    /// Brightest area of a small copy, so one stray pixel doesn't darken the whole photo.
    private static func brightest(in image: CGImage) -> StyleColor {
        let width = 96, height = max(1, min(96, 96 * image.height / max(1, image.width)))
        guard let context = canvas(width, height) else { return .white }
        context.interpolationQuality = .medium
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let data = context.data else { return .white }
        let bytes = data.assumingMemoryBound(to: UInt8.self)
        var best = StyleColor.nearBlack
        for row in 0..<height {
            for column in 0..<width {
                let offset = row * context.bytesPerRow + column * 4
                let pixel = StyleColor(red: Double(bytes[offset]) / 255, green: Double(bytes[offset + 1]) / 255, blue: Double(bytes[offset + 2]) / 255)
                if pixel.luminance > best.luminance { best = pixel }
            }
        }
        return best
    }

    private static func canvas(_ width: Int, _ height: Int) -> CGContext? {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        return CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    }
}
