import Foundation
import Testing
@testable import NotchThing

@Suite("OnboardingTour")
struct OnboardingTourTests {
    private func makeTour(trusted: Bool = true, hasDropTarget: Bool = true) -> (OnboardingTour, NotchWindowState) {
        let state = NotchWindowState()
        let tour = OnboardingTour(
            windowState: state,
            context: .init(isPill: false, hoverToExpand: true, hasDropTarget: hasDropTarget, canTrySample: true, enabledCount: 4),
            trustCheck: { trusted }
        )
        tour.start()
        return (tour, state)
    }

    private func showToast(_ state: NotchWindowState, _ kind: NotchToastKind) {
        state.toastMessage = "t"
        state.toastKind = kind
        state.toastID = UUID()
    }

    @Test("Hover step completes when the real HUD expands")
    func hoverAdvances() {
        let (tour, state) = makeTour()
        #expect(tour.step == .hover)
        #expect(tour.counter == "3 / 5")
        state.isExpanded = true
        tour.evaluate()
        #expect(tour.step == .hotkey)
        tour.finish()
    }

    @Test("⌥N advances the hotkey step to drop")
    func hotkeyAdvances() {
        let (tour, _) = makeTour()
        tour.notNow()
        tour.hotkeyFired()
        #expect(tour.step == .drop)
        tour.finish()
    }

    @Test("A failed drop keeps the tour on step 5; a success finishes it")
    func dropOutcomes() {
        let (tour, state) = makeTour()
        tour.notNow()
        tour.notNow()
        #expect(tour.step == .drop)
        showToast(state, .resolving)
        tour.evaluate()
        #expect(tour.step == .drop)
        showToast(state, .error)
        tour.evaluate()
        #expect(tour.step == .drop)
        #expect(tour.dropFailed)
        showToast(state, .success)
        tour.evaluate()
        #expect(tour.step == .done)
        #expect(tour.counter == "5 / 5")
        tour.finish()
    }

    @Test("With nothing to drop into, step 5 is skipped")
    func noDropTargetSkipsDrop() {
        let (tour, _) = makeTour(hasDropTarget: false)
        tour.notNow()
        tour.notNow()
        #expect(tour.step == .done)
        tour.finish()
    }

    @Test("Missing Accessibility shows 4a; finish fires onEnd once")
    func trustAndFinish() {
        let (tour, _) = makeTour(trusted: false)
        #expect(!tour.isTrusted)
        var ends = 0
        tour.onEnd = { ends += 1 }
        tour.finish()
        tour.finish()
        #expect(ends == 1)
        tour.hotkeyFired()
        #expect(tour.step == .hover)
    }

    @Test("Paper is the default icon and maps to the bundle's AppIcon.icns")
    func appIconDefaults() {
        UserDefaults.standard.removeObject(forKey: AppIconManager.defaultsKey)
        #expect(AppIconManager.current == .paper)
        #expect(AppIconChoice.paper.resourceName == "AppIcon")
        #expect(Set(AppIconChoice.allCases.map(\.resourceName)).count == 3)
    }
}
