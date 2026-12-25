import SwiftUI

/// Border width and plugin color lookups shared by the HUD and Settings.
enum NotchAuraStyle {
    static func rimWidth(
        isDraggingOver: Bool,
        rimStyle: String
    ) -> CGFloat {
        if isDraggingOver { return 1.5 }
        return rimStyle == "none" ? 0 : 1
    }

    static func color(for token: NotchColorToken?) -> Color {
        switch token {
        case .purple: MagnetiteColor.accentPurple
        case .amber: MagnetiteColor.accentAmber
        case .blue: MagnetiteColor.accentBlue
        case .green: MagnetiteColor.equalizerGreen
        case .red: MagnetiteColor.accentRed
        default: Color.white
        }
    }

    /// Whether `text` is already written somewhere in `node`.
    static func shows(_ text: String, in node: NotchNode?) -> Bool {
        switch node {
        case .hstack(_, _, _, let children, _), .vstack(_, _, _, let children, _),
             .grid(_, _, let children), .scroll(_, _, let children):
            children.contains { shows(text, in: $0) }
        default: textValue(of: node) == text
        }
    }

    static func textValue(of node: NotchNode?) -> String? {
        guard let node else { return nil }
        switch node {
        case .text(let value, _, _, _, _, _): return value
        case .badge(let label, _, _): return label
        default: return nil
        }
    }
}
