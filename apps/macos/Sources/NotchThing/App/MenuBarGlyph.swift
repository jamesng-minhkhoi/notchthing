import AppKit

/// Menu bar template glyph: the Plugin Faces app icon reduced to three stacked modules
/// (two eyes, a module with a side piece snapping in, one eye). Template, so macOS tints it.
enum MenuBarGlyph {
    static func image() -> NSImage {
        let img = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            NSColor.black.setFill()
            module(NSRect(x: 2, y: 1.5, width: 13, height: 4.6), holes: [NSRect(x: 5.6, y: 2.95, width: 1.7, height: 1.7), NSRect(x: 9.2, y: 2.95, width: 1.7, height: 1.7)])
            module(NSRect(x: 1.5, y: 6.7, width: 9.6, height: 4.6), holes: [NSRect(x: 4.2, y: 8.15, width: 4.2, height: 1.7)])
            module(NSRect(x: 12.1, y: 6.7, width: 4.4, height: 4.6), holes: [])
            module(NSRect(x: 2, y: 11.9, width: 13, height: 4.6), holes: [NSRect(x: 7.65, y: 13.35, width: 1.7, height: 1.7)])
            return true
        }
        img.isTemplate = true
        img.accessibilityDescription = "NotchThing"
        return img
    }

    /// Filled capsule with capsule-shaped holes punched out (even-odd).
    private static func module(_ rect: NSRect, holes: [NSRect]) {
        let path = NSBezierPath(roundedRect: rect, xRadius: rect.height / 2, yRadius: rect.height / 2)
        for hole in holes { path.append(NSBezierPath(roundedRect: hole, xRadius: hole.height / 2, yRadius: hole.height / 2)) }
        path.windingRule = .evenOdd
        path.fill()
    }
}
