import CoreGraphics
import SwiftUI
import Testing
@testable import NotchThing

@Suite("NotchUIContracts")
struct NotchUIContractTests {
    @Test("Screenshot capture default: hideInScreenShare must default to false")
    func hideInScreenShareDefaultsToFalse() {
        #expect(NotchSettingsDefaults.hideInScreenShare == false)
    }

    @Test("NotchMorphMetrics resolves Collapsed Notch, Floating Pill, Dedicated View, and Overview accurately")
    func morphMetricsAcrossAllFourStates() {
        let collapsedNotch = NotchMorphMetrics.resolve(
            isExpanded: false,
            isStudioOverview: false,
            useNotchStyle: true,
            hasHardwareNotch: true,
            hardwareNotchHeight: 34,
            isAdPlaying: false,
            collapsedWidth: 220,
            collapsedHeight: 30,
            expandedWidth: 432,
            cornerRadius: 12,
            pillTopOffset: 10
        )
        #expect(collapsedNotch.topEarRadius == 7)
        #expect(collapsedNotch.topCornerRadius == 0)
        #expect(collapsedNotch.topOffset == 0)
        #expect(collapsedNotch.targetHeight == 34)
        #expect(collapsedNotch.closeTopStroke == false)

        let floatingPill = NotchMorphMetrics.resolve(
            isExpanded: false,
            isStudioOverview: false,
            useNotchStyle: false,
            hasHardwareNotch: false,
            hardwareNotchHeight: 32,
            isAdPlaying: false,
            collapsedWidth: 220,
            collapsedHeight: 30,
            expandedWidth: 432,
            cornerRadius: 12,
            pillTopOffset: 10
        )
        #expect(floatingPill.topEarRadius == 0)
        #expect(floatingPill.topCornerRadius > 0)
        #expect(floatingPill.bottomRadius == floatingPill.topCornerRadius)
        #expect(floatingPill.topOffset == 10)
        #expect(floatingPill.targetWidth == 220)
        #expect(floatingPill.closeTopStroke == true)

        let dedicated = NotchMorphMetrics.resolve(
            isExpanded: true,
            isStudioOverview: false,
            useNotchStyle: true,
            hasHardwareNotch: true,
            hardwareNotchHeight: 34,
            isAdPlaying: false,
            collapsedWidth: 220,
            collapsedHeight: 30,
            expandedWidth: 432,
            cornerRadius: 12,
            pillTopOffset: 10
        )
        #expect(dedicated.topEarRadius == 11)
        #expect(dedicated.topCornerRadius == 0)
        #expect(dedicated.bottomRadius == MagnetiteRadius.hud)
        #expect(dedicated.targetWidth == 454)
        #expect(dedicated.topOffset == 0)

        let overview = NotchMorphMetrics.resolve(
            isExpanded: true,
            isStudioOverview: true,
            useNotchStyle: true,
            hasHardwareNotch: true,
            hardwareNotchHeight: 34,
            isAdPlaying: false,
            collapsedWidth: 220,
            collapsedHeight: 30,
            expandedWidth: 432,
            cornerRadius: 12,
            pillTopOffset: 10
        )
        #expect(overview.targetWidth == 744)
        #expect(overview.topEarRadius == 11)
        #expect(overview.topOffset == 0)
    }

    @Test("NotchMorphShape produces valid continuous paths across Notch, Mid-Morph, and Pill states")
    func morphShapeProducesValidPaths() {
        let rect = CGRect(x: 0, y: 0, width: 240, height: 34)
        let notchPath = NotchMorphShape(topEarRadius: 7, topCornerRadius: 0, bottomRadius: 12).path(in: rect)
        let midPath = NotchMorphShape(topEarRadius: 3.5, topCornerRadius: 7.5, bottomRadius: 13.5).path(in: rect)
        let pillPath = NotchMorphShape(topEarRadius: 0, topCornerRadius: 15, bottomRadius: 15).path(in: rect)

        #expect(!notchPath.isEmpty)
        #expect(!midPath.isEmpty)
        #expect(!pillPath.isEmpty)
        #expect(notchPath.boundingRect.width > 200)
        #expect(pillPath.boundingRect.height >= 33)
    }

    @Test("HUD rimWidth keeps Border Off consistent across collapsed and expanded states")
    func hudRimWidthConsistentAcrossStates() {
        #expect(NotchAuraStyle.rimWidth(isDraggingOver: false, rimStyle: "none") == 0)
        #expect(NotchAuraStyle.rimWidth(isDraggingOver: false, rimStyle: "subtle") == 1)
        #expect(NotchAuraStyle.rimWidth(isDraggingOver: true, rimStyle: "none") == 1.5)
    }

    @Test("Retiring Shell style keeps Stealth Mono people on gray and leaves everyone else alone")
    func retireShellStyle() {
        for (old, signals) in [("stealth", "mono"), ("halo", "alive"), ("glass", "alive")] {
            let defaults = UserDefaults.temporary()
            defaults.set(old, forKey: "nmp.hudGlowStyle")
            defaults.set("blue", forKey: "nmp.auraColorOverride")
            defaults.set("alive", forKey: NotchSettingsKey.statusSignalStyle)
            NotchSettingsDefaults.retireShellStyle(defaults: defaults)
            #expect(defaults.string(forKey: NotchSettingsKey.statusSignalStyle) == signals)
            #expect(defaults.object(forKey: "nmp.hudGlowStyle") == nil)
            #expect(defaults.object(forKey: "nmp.auraColorOverride") == nil)
        }
    }

    @Test("NotchLayoutGeometry translates Floating Pill horizontally and clamps within screen bounds")
    func horizontalTranslationAndClamping() {
        let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let centered = NotchLayoutGeometry.panelX(
            screenFrame: screen, panelWidth: 800, pillAlignment: "center", horizontalOffset: 0
        )
        #expect(centered == 356)

        let shiftedRight = NotchLayoutGeometry.panelX(
            screenFrame: screen, panelWidth: 800, pillAlignment: "center", horizontalOffset: 200
        )
        #expect(shiftedRight == 556)

        let clampedRight = NotchLayoutGeometry.panelX(
            screenFrame: screen, panelWidth: 800, pillAlignment: "center", horizontalOffset: 600
        )
        #expect(clampedRight == 700)

        let hardwareNotchLocked = NotchLayoutGeometry.panelX(
            screenFrame: screen, panelWidth: 800, pillAlignment: nil, horizontalOffset: 240
        )
        #expect(hardwareNotchLocked == 356)
    }

    @Test("NotchLayoutGeometry hoverZoneContains excludes bottom rim in compact and topEdge modes")
    func hoverZoneContainment() {
        let pillSize = CGSize(width: 200, height: 30)
        #expect(NotchLayoutGeometry.hoverZoneContains(
            point: CGPoint(x: 100, y: 27), bounds: pillSize, zone: .full, applyHorizontalInset: true
        ))
        #expect(!NotchLayoutGeometry.hoverZoneContains(
            point: CGPoint(x: 100, y: 26), bounds: pillSize, zone: .compact, applyHorizontalInset: true
        ))
        #expect(!NotchLayoutGeometry.hoverZoneContains(
            point: CGPoint(x: 10, y: 10), bounds: pillSize, zone: .compact, applyHorizontalInset: true
        ))
        #expect(NotchLayoutGeometry.hoverZoneContains(
            point: CGPoint(x: 10, y: 10), bounds: pillSize, zone: .compact, applyHorizontalInset: false
        ))
        #expect(NotchLayoutGeometry.hoverZoneContains(
            point: CGPoint(x: 100, y: 10), bounds: pillSize, zone: .compact, applyHorizontalInset: true
        ))
        #expect(!NotchLayoutGeometry.hoverZoneContains(
            point: CGPoint(x: 100, y: 16), bounds: pillSize, zone: .topEdge, applyHorizontalInset: true
        ))
        #expect(NotchLayoutGeometry.hoverZoneContains(
            point: CGPoint(x: 100, y: 6), bounds: pillSize, zone: .topEdge, applyHorizontalInset: true
        ))
    }
}
