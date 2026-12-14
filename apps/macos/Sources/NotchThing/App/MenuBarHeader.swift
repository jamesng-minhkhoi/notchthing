import AppKit
import SwiftUI

/// Identity row at the top of the menu bar menu: the chosen app icon, the name and the live
/// update status. Clicking it (or Return while highlighted) opens Settings › Updates.
final class MenuBarHeaderView: NSView {
    static let height: CGFloat = 52

    private let updateManager: UpdateManager
    private let onOpen: () -> Void

    init(updateManager: UpdateManager, onOpen: @escaping () -> Void) {
        self.updateManager = updateManager
        self.onOpen = onOpen
        super.init(frame: NSRect(x: 0, y: 0, width: 260, height: Self.height))
        autoresizingMask = [.width]
        let host = NSHostingView(rootView: MenuBarHeaderContent(updateManager: updateManager))
        host.frame = bounds
        host.autoresizingMask = [.width, .height]
        addSubview(host)
        setAccessibilityElement(true)
        setAccessibilityRole(.menuItem)
        setAccessibilityHelp("Opens Updates in Settings")
    }

    required init?(coder: NSCoder) { nil }

    /// The hosted SwiftUI content is display-only; this view takes every click.
    override func hitTest(_ point: NSPoint) -> NSView? { frame.contains(point) ? self : nil }

    override func draw(_ dirtyRect: NSRect) {
        guard enclosingMenuItem?.isHighlighted == true else { return }
        NSColor.quaternaryLabelColor.setFill()
        NSBezierPath(roundedRect: bounds.insetBy(dx: 5, dy: 1), xRadius: 6, yRadius: 6).fill()
    }

    override func mouseUp(with event: NSEvent) {
        enclosingMenuItem?.menu?.cancelTracking()
        Task { @MainActor in self.onOpen() }
    }

    override func accessibilityLabel() -> String? {
        "NotchThing, \(MenuBarHeaderContent.statusText(updateManager))"
    }

    override func accessibilityPerformPress() -> Bool {
        enclosingMenuItem?.menu?.cancelTracking()
        onOpen()
        return true
    }
}

struct MenuBarHeaderContent: View {
    let updateManager: UpdateManager
    @AppStorage(AppIconManager.defaultsKey) private var iconChoice = AppIconChoice.paper.rawValue

    var body: some View {
        HStack(spacing: 10) {
            Image(nsImage: AppIconManager.logo)
                .resizable().interpolation(.high)
                .frame(width: 36, height: 36)
                .id(iconChoice)
            VStack(alignment: .leading, spacing: 2) {
                Text("NotchThing")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
                HStack(spacing: 6) {
                    Circle().fill(Self.dotColor(updateManager.status)).frame(width: 7, height: 7)
                    Text(Self.statusText(updateManager))
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }
            .lineLimit(1)
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.leading, 14)
        .padding(.trailing, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityHidden(true)
    }

    /// Same words as the Settings sidebar status line; the version rides along unless a newer one is named.
    static func statusText(_ updateManager: UpdateManager) -> String {
        if let version = updateManager.availableVersion { return "Update \(version) available" }
        return "\(SettingsSidebar.statusLine(updateManager)) · \(updateManager.currentShortVersion)"
    }

    static func dotColor(_ status: UpdateCheckStatus) -> Color {
        switch status {
        case .upToDate: return Color(nsColor: .systemGreen)
        case .available: return SettingsPalette.accent
        case .error: return Color(nsColor: .systemRed)
        case .checking, .idle: return Color(nsColor: .systemGray)
        }
    }
}
