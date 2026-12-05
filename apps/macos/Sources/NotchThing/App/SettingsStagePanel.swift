import SwiftUI

/// 214pt fake-desktop stage (wallpaper + menu bar) shared by the Plugins and Appearance panes.
struct SettingsStagePanel<Content: View>: View {
    var height: CGFloat = 214
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack(alignment: .top) {
            SettingsWallpaper()
            SettingsMenuBarStrip()
            content()
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// Gradient wallpaper: radial #5F83E6 top-left, #7B3F86 bottom-right, #4B2F72 bottom-left
/// over linear 160° #3D57BE → #3346A8 → #3B3C8E.
struct SettingsWallpaper: View {
    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack {
                LinearGradient(
                    stops: [
                        .init(color: Color(red: 61 / 255, green: 87 / 255, blue: 190 / 255), location: 0),
                        .init(color: Color(red: 51 / 255, green: 70 / 255, blue: 168 / 255), location: 0.55),
                        .init(color: Color(red: 59 / 255, green: 60 / 255, blue: 142 / 255), location: 1)
                    ],
                    startPoint: UnitPoint(x: 0.33, y: 0.03),
                    endPoint: UnitPoint(x: 0.67, y: 0.97)
                )
                blob(Color(red: 75 / 255, green: 47 / 255, blue: 114 / 255), at: CGPoint(x: 0.20, y: 1.10), radii: CGSize(width: 0.40, height: 0.60), stop: 0.70, in: size)
                blob(Color(red: 123 / 255, green: 63 / 255, blue: 134 / 255), at: CGPoint(x: 0.85, y: 1.10), radii: CGSize(width: 0.50, height: 0.70), stop: 0.65, in: size)
                blob(Color(red: 95 / 255, green: 131 / 255, blue: 230 / 255), at: CGPoint(x: 0.12, y: 0.0), radii: CGSize(width: 0.60, height: 0.80), stop: 0.60, in: size)
            }
        }
        .accessibilityHidden(true)
    }

    /// CSS `radial-gradient(rx% ry% at x% y%, color 0%, transparent stop%)` equivalent.
    private func blob(_ color: Color, at center: CGPoint, radii: CGSize, stop: CGFloat, in size: CGSize) -> some View {
        Ellipse()
            .fill(EllipticalGradient(colors: [color, color.opacity(0)], center: .center, startRadiusFraction: 0, endRadiusFraction: 0.5 * stop))
            .frame(width: 2 * radii.width * size.width, height: 2 * radii.height * size.height)
            .position(x: center.x * size.width, y: center.y * size.height)
    }
}

struct SettingsMenuBarStrip: View {
    var body: some View {
        HStack(spacing: 0) {
            HStack(spacing: 12) {
                Text("Finder").fontWeight(.semibold)
                Text("File")
                Text("Edit")
                Text("View")
            }
            Spacer()
            TimelineView(.everyMinute) { context in
                Text(context.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                    + Text("  ")
                    + Text(context.date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)))
            }
        }
        .font(.system(size: 12, weight: .medium))
        .tracking(-0.12)
        .foregroundStyle(Color.white.opacity(0.92))
        .padding(.horizontal, 14)
        .frame(height: 26)
        .accessibilityHidden(true)
    }
}
