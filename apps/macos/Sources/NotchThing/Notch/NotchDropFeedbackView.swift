import AppKit
import ImageIO
import SwiftUI

struct ChromaPalette: Sendable, Equatable {
    let primary: Color
    let secondary: Color

    static let fallback = ChromaPalette(
        primary: Color(red: 129 / 255, green: 140 / 255, blue: 248 / 255),
        secondary: Color(red: 228 / 255, green: 228 / 255, blue: 231 / 255)
    )
    static let resolving = ChromaPalette(
        primary: Color(red: 129 / 255, green: 140 / 255, blue: 248 / 255),
        secondary: Color(red: 199 / 255, green: 210 / 255, blue: 254 / 255)
    )
    static let duplicate = ChromaPalette(
        primary: Color(red: 251 / 255, green: 191 / 255, blue: 36 / 255),
        secondary: Color(red: 253 / 255, green: 230 / 255, blue: 138 / 255)
    )
    static let error = ChromaPalette(
        primary: Color(red: 248 / 255, green: 113 / 255, blue: 113 / 255),
        secondary: Color(red: 251 / 255, green: 113 / 255, blue: 133 / 255)
    )
    static let batch = ChromaPalette(
        primary: Color(red: 56 / 255, green: 189 / 255, blue: 248 / 255),
        secondary: Color(red: 129 / 255, green: 140 / 255, blue: 248 / 255)
    )

    static func fixed(for kind: NotchToastKind) -> ChromaPalette? {
        switch kind {
        case .resolving: .resolving
        case .duplicate: .duplicate
        case .error: .error
        case .batch: .batch
        case .success: nil
        }
    }
}

private final class SampledPaletteBox: NSObject, @unchecked Sendable {
    let palette: ChromaPalette
    init(_ palette: ChromaPalette) { self.palette = palette }
}

enum ArtworkChromaSampler {
    private static let cache: NSCache<NSURL, SampledPaletteBox> = {
        let c = NSCache<NSURL, SampledPaletteBox>()
        c.countLimit = 48
        return c
    }()
    private static var inFlight: [URL: Task<ChromaPalette?, Never>] = [:]

    static func sample(from urlString: String?) async -> ChromaPalette {
        guard let urlString, let url = URL(string: urlString) else { return .fallback }
        let key = url as NSURL
        if let cached = cache.object(forKey: key) {
            return cached.palette
        }
        if let existing = inFlight[url] {
            return await existing.value ?? .fallback
        }
        let task = Task.detached(priority: .utility) {
            await fetchAndExtractPalette(from: url)
        }
        inFlight[url] = task
        let palette = await task.value ?? .fallback
        inFlight[url] = nil
        cache.setObject(SampledPaletteBox(palette), forKey: key)
        return palette
    }

    nonisolated private static func fetchAndExtractPalette(from url: URL) async -> ChromaPalette? {
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let source = CGImageSourceCreateWithData(data as CFData, nil),
               let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) {
                return extractPalette(from: cgImage)
            }
            if let image = NSImage(data: data),
               let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) {
                return extractPalette(from: cgImage)
            }
            return nil
        } catch {
            return nil
        }
    }

    nonisolated private static func extractPalette(from cgImage: CGImage) -> ChromaPalette? {
        var pixels = [UInt8](repeating: 0, count: 4 * 2 * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &pixels,
            width: 4,
            height: 2,
            bitsPerComponent: 8,
            bytesPerRow: 16,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        ctx.interpolationQuality = .low
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: 4, height: 2))

        let left = boostedColor(r: pixels[0], g: pixels[1], b: pixels[2])
        let rightIdx = 5 * 4
        let right = boostedColor(r: pixels[rightIdx], g: pixels[rightIdx + 1], b: pixels[rightIdx + 2])
        return ChromaPalette(primary: left, secondary: right)
    }

    nonisolated private static func boostedColor(r: UInt8, g: UInt8, b: UInt8) -> Color {
        let base = NSColor(
            calibratedRed: CGFloat(r) / 255,
            green: CGFloat(g) / 255,
            blue: CGFloat(b) / 255,
            alpha: 1
        )
        var h: CGFloat = 0, s: CGFloat = 0, v: CGFloat = 0, a: CGFloat = 0
        base.getHue(&h, saturation: &s, brightness: &v, alpha: &a)
        let tuned = NSColor(
            calibratedHue: h,
            saturation: s < 0.10 ? s : max(s, 0.52),
            brightness: max(v, 0.78),
            alpha: 1
        )
        return Color(nsColor: tuned)
    }
}

struct NotchChromaBloomOverlay: View {
    let kind: NotchToastKind
    let artworkURLString: String?

    @State private var sampledPalette: ChromaPalette = .fallback
    @State private var orbScale: CGFloat = 0.65
    @State private var orbOpacity: Double = 0
    @State private var orbShift: CGFloat = -10
    @State private var lineScaleX: CGFloat = 0.10
    @State private var lineOpacity: Double = 0
    @State private var scanProgress: CGFloat = -0.65

    private var activePalette: ChromaPalette {
        ChromaPalette.fixed(for: kind) ?? sampledPalette
    }

    var body: some View {
        ZStack {
            Ellipse()
                .fill(
                    RadialGradient(
                        stops: [
                            .init(color: activePalette.primary.opacity(0.36), location: 0.0),
                            .init(color: activePalette.secondary.opacity(0.16), location: 0.48),
                            .init(color: .clear, location: 0.78)
                        ],
                        center: .center,
                        startRadius: 4,
                        endRadius: 105
                    )
                )
                .frame(width: 200, height: 150)
                .blur(radius: 18)
                .scaleEffect(orbScale)
                .opacity(orbOpacity)
                .offset(x: -112 + orbShift, y: 2)

            Ellipse()
                .fill(
                    RadialGradient(
                        stops: [
                            .init(color: activePalette.secondary.opacity(0.26), location: 0.0),
                            .init(color: activePalette.primary.opacity(0.08), location: 0.52),
                            .init(color: .clear, location: 0.80)
                        ],
                        center: .center,
                        startRadius: 4,
                        endRadius: 95
                    )
                )
                .frame(width: 180, height: 112)
                .blur(radius: 16)
                .scaleEffect(orbScale)
                .opacity(orbOpacity * 0.9)
                .offset(x: -54 + orbShift * 0.5, y: 42)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .bottom) {
            if kind == .resolving {
                resolvingBottomTelemetryRibbon
            } else {
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0.0),
                                .init(color: activePalette.primary.opacity(0.84), location: 0.34),
                                .init(color: activePalette.secondary.opacity(0.84), location: 0.66),
                                .init(color: .clear, location: 1.0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 270, height: 1.5)
                    .scaleEffect(x: lineScaleX, y: 1, anchor: .center)
                    .opacity(lineOpacity)
            }
        }
        .allowsHitTesting(false)
        .task(id: artworkURLString) {
            guard kind == .success else { return }
            let sampled = await ArtworkChromaSampler.sample(from: artworkURLString)
            withAnimation(.easeInOut(duration: 0.35)) { sampledPalette = sampled }
        }
        .task(id: kind) {
            await runBloomAnimation()
        }
    }

    private var resolvingBottomTelemetryRibbon: some View {
        GeometryReader { geo in
            let barWidth = geo.size.width * 0.48
            Capsule(style: .continuous)
                .fill(
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: ChromaPalette.resolving.primary.opacity(0.70), location: 0.28),
                            .init(color: Color.white.opacity(0.95), location: 0.50),
                            .init(color: ChromaPalette.resolving.secondary.opacity(0.75), location: 0.72),
                            .init(color: .clear, location: 1.0)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: barWidth, height: 2)
                .shadow(color: ChromaPalette.resolving.primary.opacity(0.7), radius: 5, y: -1)
                .offset(x: MagnetiteMotion.reduceMotion
                    ? (geo.size.width - barWidth) / 2
                    : geo.size.width * scanProgress)
        }
        .frame(height: 2)
    }

    @MainActor
    private func runBloomAnimation() async {
        if MagnetiteMotion.reduceMotion {
            orbScale = 1.0
            orbShift = 0
            lineScaleX = 0.85
            withAnimation(.easeOut(duration: 0.18)) {
                orbOpacity = 0.88
                lineOpacity = 0.82
            }
            return
        }
        if kind == .resolving {
            scanProgress = -0.55
            withAnimation(.easeOut(duration: 0.28)) {
                orbScale = 1.02
                orbOpacity = 0.92
                orbShift = 2
            }
            withAnimation(.easeInOut(duration: 1.10).repeatForever(autoreverses: false)) {
                scanProgress = 1.10
            }
            return
        }
        withAnimation(.easeOut(duration: 0.34)) {
            orbScale = 1.08
            orbOpacity = 1.0
            orbShift = 6
            lineScaleX = 1.0
            lineOpacity = 0.92
        }
        try? await Task.sleep(for: .milliseconds(360))
        guard !Task.isCancelled else { return }
        let settleDuration = kind == .error ? 2.85 : 2.50
        withAnimation(.easeInOut(duration: settleDuration)) {
            orbScale = 0.88
            orbOpacity = 0.20
            orbShift = 10
            lineScaleX = 0.08
            lineOpacity = 0.15
        }
    }
}

struct NotchToastBanner: View {
    let title: String
    let subtitle: String?
    let track: TrackRecord?
    let kind: NotchToastKind
    let showPlayAction: Bool
    let onPlay: ((TrackRecord) -> Void)?
    let onEnqueueNext: ((TrackRecord) -> Void)?

    @State private var sampledPalette: ChromaPalette = .fallback
    @State private var artScale: CGFloat = 0.88

    private var activePalette: ChromaPalette {
        ChromaPalette.fixed(for: kind) ?? sampledPalette
    }

    private var tagLabel: String {
        switch kind {
        case .resolving: "RESOLVING"
        case .success: showPlayAction ? "STASHED" : "PLAYING NOW"
        case .duplicate: "IN LIBRARY"
        case .error:
            title.localizedCaseInsensitiveContains("limit") ? "LIMIT REACHED" : "UNSUPPORTED"
        case .batch: "BATCH STASHED"
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            leadingTile
                .scaleEffect(artScale)
            VStack(alignment: .leading, spacing: 2) {
                if !kind.isPlain(track: track) {
                    Text(tagLabel)
                        .font(.system(size: 9.5, weight: .semibold))
                        .tracking(0.5)
                        .foregroundStyle(activePalette.primary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(activePalette.primary.opacity(0.15))
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(activePalette.primary.opacity(0.30), lineWidth: 0.75)
                                )
                        )
                }
                if let track, kind == .success || kind == .duplicate {
                    Text(track.title)
                        .font(MagnetiteFont.rowTitle)
                        .foregroundStyle(MagnetiteColor.textPrimary)
                        .lineLimit(1)
                    Text(kind == .duplicate ? "Already stashed · Tap Play" : "\(track.artist) · \(title)")
                        .font(MagnetiteFont.rowSub)
                        .foregroundStyle(MagnetiteColor.textSecondary)
                        .lineLimit(1)
                } else {
                    Text(title)
                        .font(MagnetiteFont.rowTitle)
                        .foregroundStyle(MagnetiteColor.textPrimary)
                        .lineLimit(1)
                    if let subtitle {
                        Text(subtitle)
                            .font(MagnetiteFont.rowSub)
                            .foregroundStyle(MagnetiteColor.textSecondary)
                            .lineLimit(1)
                    }
                }
            }
            Spacer(minLength: 4)
            if let track, kind == .success || kind == .duplicate {
                if showPlayAction, let onPlay {
                    PrimaryPillButton(title: "Play") { onPlay(track) }.fixedSize()
                }
                if let onEnqueueNext {
                    SoftPillButton(title: "Next") { onEnqueueNext(track) }.fixedSize()
                }
            }
        }
        .padding(.vertical, 4)
        .task(id: track?.artworkURLString) {
            guard kind == .success else { return }
            let sampled = await ArtworkChromaSampler.sample(from: track?.artworkURLString)
            withAnimation(.easeInOut(duration: 0.35)) { sampledPalette = sampled }
        }
        .onAppear {
            if MagnetiteMotion.reduceMotion {
                artScale = 1.0
            } else {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.70)) { artScale = 1.0 }
            }
        }
    }

    @ViewBuilder
    private var leadingTile: some View {
        switch kind {
        case .resolving:
            ZStack {
                RoundedRectangle(cornerRadius: MagnetiteRadius.art, style: .continuous)
                    .fill(activePalette.primary.opacity(0.12))
                    .overlay(
                        RoundedRectangle(cornerRadius: MagnetiteRadius.art, style: .continuous)
                            .strokeBorder(activePalette.primary.opacity(0.28), lineWidth: 1)
                    )
                ProgressView()
                    .controlSize(.small)
                    .tint(activePalette.secondary)
            }
            .frame(width: 48, height: 48)
            .shadow(color: activePalette.primary.opacity(0.35), radius: 12)
        case .error:
            ZStack {
                RoundedRectangle(cornerRadius: MagnetiteRadius.art, style: .continuous)
                    .fill(activePalette.primary.opacity(0.13))
                    .overlay(
                        RoundedRectangle(cornerRadius: MagnetiteRadius.art, style: .continuous)
                            .strokeBorder(activePalette.primary.opacity(0.34), lineWidth: 1)
                    )
                Image(systemName: "exclamationmark")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(activePalette.primary)
            }
            .frame(width: 48, height: 48)
            .shadow(color: activePalette.primary.opacity(0.36), radius: 14)
        case .batch(let count):
            ZStack {
                RoundedRectangle(cornerRadius: MagnetiteRadius.art, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [activePalette.primary.opacity(0.85), activePalette.secondary.opacity(0.85)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Text("+\(count)")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.white)
            }
            .frame(width: 48, height: 48)
            .shadow(color: activePalette.primary.opacity(0.38), radius: 14)
        case .success where track == nil:
            Image(systemName: "checkmark")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(MagnetiteColor.textPrimary)
                .frame(width: 48, height: 48)
                .background(MagnetiteColor.rowActive, in: RoundedRectangle(cornerRadius: MagnetiteRadius.art, style: .continuous))
        case .success, .duplicate:
            NotchArtworkTile(size: 48, radius: MagnetiteRadius.art, artworkURLString: track?.artworkURLString)
                .shadow(color: activePalette.primary.opacity(0.42), radius: 14)
                .shadow(color: activePalette.secondary.opacity(0.28), radius: 6)
        }
    }
}
