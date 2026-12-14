import AppKit
import SwiftUI
import Testing
@testable import NotchThing

@Suite("MenuBarHeader")
struct MenuBarHeaderTests {
    @Test func statusTextFollowsUpdateState() {
        let um = UpdateManager()
        let version = um.currentShortVersion
        um.status = .upToDate
        #expect(MenuBarHeaderContent.statusText(um) == "Up to date · \(version)")
        um.status = .checking
        #expect(MenuBarHeaderContent.statusText(um) == "Checking… · \(version)")
        um.status = .error("offline")
        #expect(MenuBarHeaderContent.statusText(um) == "Couldn’t check · \(version)")
        um.status = .available(version: "9.9.9", notes: [], sizeLabel: nil, canSparkleInstall: true, releaseURL: nil)
        #expect(MenuBarHeaderContent.statusText(um) == "Update 9.9.9 available")
    }

    @Test func headerClickOpensAndCancelsMenu() {
        var opened = 0
        let view = MenuBarHeaderView(updateManager: UpdateManager()) { opened += 1 }
        let menu = NSMenu()
        let item = NSMenuItem(title: "NotchThing", action: nil, keyEquivalent: "")
        item.view = view
        menu.addItem(item)
        #expect(view.hitTest(NSPoint(x: 20, y: 20)) === view)
        #expect(view.accessibilityPerformPress())
        #expect(opened == 1)
        #expect(view.accessibilityLabel()?.hasPrefix("NotchThing, ") == true)
    }

    /// `NT_RENDER_DIR=… swift test --filter MenuBarHeader` writes light and dark captures for review.
    @Test func renderHeader() async {
        guard let dir = ProcessInfo.processInfo.environment["NT_RENDER_DIR"] else { return }
        let um = UpdateManager()
        let states: [(String, UpdateCheckStatus)] = [
            ("uptodate", .upToDate),
            ("available", .available(version: "2.5.3", notes: [], sizeLabel: nil, canSparkleInstall: true, releaseURL: nil)),
        ]
        for (appearance, name) in [(NSAppearance.Name.darkAqua, "dark"), (.aqua, "light")] {
            for (label, status) in states {
                um.status = status
                let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: MenuBarHeaderView.height), styleMask: [.borderless], backing: .buffered, defer: false)
                win.appearance = NSAppearance(named: appearance)
                win.backgroundColor = appearance == .darkAqua ? NSColor(white: 0.16, alpha: 1) : NSColor(white: 0.93, alpha: 1)
                let view = MenuBarHeaderView(updateManager: um) {}
                view.frame = NSRect(x: 0, y: 0, width: 300, height: MenuBarHeaderView.height)
                win.contentView = view
                win.orderFrontRegardless()
                try? await Task.sleep(for: .milliseconds(500))
                guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { continue }
                view.cacheDisplay(in: view.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?
                    .write(to: URL(fileURLWithPath: dir).appendingPathComponent("menu-header-\(name)-\(label).png"))
                win.orderOut(nil)
            }
        }
    }
}
