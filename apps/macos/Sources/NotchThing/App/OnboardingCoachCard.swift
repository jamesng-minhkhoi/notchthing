import SwiftUI

/// The tour's coach card. It lives in the HUD's own VStack, directly under the morph shape,
/// so it rides every expand / collapse in the same transaction (motion spec 03, M20).
struct OnboardingCoachCard: View {
    let tour: OnboardingTour

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(tour.counter)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(SettingsPalette.muted)
                    .contentTransition(MagnetiteMotion.reduceMotion ? .identity : .numericText())
                Spacer()
                if tour.step != .done {
                    CoachLink(title: "Skip tour", action: tour.finish)
                }
            }
            .padding(.bottom, 10)
            ZStack(alignment: .topLeading) {
                stepContent
                    .id(stepKey)
                    .transition(MagnetiteMotion.silkContentTransition)
            }
        }
        .padding(16)
        .frame(width: 340, alignment: .leading)
        .background(alignment: .top) {
            ZStack(alignment: .top) {
                Rectangle()
                    .fill(SettingsPalette.paper)
                    .frame(width: 12, height: 12)
                    .rotationEffect(.degrees(45))
                    .offset(y: -6)
                RoundedRectangle(cornerRadius: 16, style: .continuous).fill(SettingsPalette.paper)
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(SettingsPalette.ink.opacity(0.12), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.5), radius: 25, y: 20)
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("NotchThing tour, step \(tour.counter)")
    }

    private var stepKey: String { "\(tour.step.rawValue)-\(tour.isTrusted)" }

    @ViewBuilder private var stepContent: some View {
        switch tour.step {
        case .hover:
            VStack(alignment: .leading, spacing: 0) {
                title(tour.context.isPill ? "Hover the pill." : "Hover the notch.",
                      tour.context.hoverToExpand ? "It opens when you point at it." : "Click it to open.")
                status(tour.context.hoverToExpand ? "Waiting for hover… a click works too" : "Waiting for a click…")
            }
        case .hotkey where !tour.isTrusted:
            VStack(alignment: .leading, spacing: 0) {
                title("That’s Overview.", "Press ⌥N to open it from any app.")
                HStack(spacing: 10) {
                    Image(systemName: "lock").font(.system(size: 13, weight: .medium)).foregroundStyle(SettingsPalette.accent)
                    Text("⌥N needs Accessibility.").font(.system(size: 12)).foregroundStyle(SettingsPalette.ink)
                    Spacer(minLength: 8)
                    SettingsSecondaryPill(title: "Allow…", action: tour.allowAccessibility)
                }
                .padding(.horizontal, 12).padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(SettingsPalette.card))
                .padding(.top, 14)
                HStack { Spacer(); CoachLink(title: "Not now", action: tour.notNow) }.padding(.top, 12)
            }
        case .hotkey:
            VStack(alignment: .leading, spacing: 0) {
                title("Now press ⌥N.", "From any app, anytime.")
                HStack(spacing: 12) {
                    HStack(spacing: 4) { keycap("⌥"); keycap("N") }
                    Spacer()
                    Label("Accessibility on", systemImage: "checkmark.circle")
                        .font(.system(size: 12)).foregroundStyle(SettingsPalette.ink)
                }
                .padding(.horizontal, 12).padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(SettingsPalette.card))
                .padding(.top, 14)
                HStack {
                    status("Waiting for ⌥N…").padding(.top, 0)
                    Spacer()
                    CoachLink(title: "Not now", action: tour.notNow)
                }
                .padding(.top, 12)
            }
        case .drop:
            VStack(alignment: .leading, spacing: 0) {
                title("Drop something on it.", "A file or a link. It goes to the right plugin.")
                if tour.dropFailed {
                    Text("That one didn’t land. Try another.")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(SettingsPalette.muted)
                        .transition(.settingsTextSwap)
                        .padding(.top, 12)
                }
                HStack {
                    if tour.context.canTrySample {
                        SettingsSecondaryPill(title: "Try a sample track", action: tour.trySample)
                    }
                    Spacer()
                    CoachLink(title: "Not now", action: tour.notNow)
                }
                .padding(.top, 14)
            }
        case .done:
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 12) {
                    Image(nsImage: AppIconManager.logo)
                        .resizable().interpolation(.high)
                        .frame(width: 48, height: 48)
                        .accessibilityHidden(true)
                        .modifier(SettingsTextsReveal(line: 0))
                    title("You’re set.", "Hover, ⌥N or drop, anytime.", revealFrom: 1)
                }
                HStack(spacing: 0) {
                    Text(tour.context.enabledCount == 0 ? "No plugins on. " : "\(tour.context.enabledCount) plugins on. ")
                        .foregroundStyle(SettingsPalette.muted)
                    Button(tour.context.enabledCount == 0 ? "Add in Settings" : "Change in Settings", action: tour.openSettings)
                        .buttonStyle(.plain)
                        .underline()
                        .foregroundStyle(SettingsPalette.ink)
                    Spacer(minLength: 8)
                    SettingsPrimaryPill(title: "Done", action: tour.finish)
                }
                .font(.system(size: 12))
                .padding(.top, 12)
                .overlay(alignment: .top) { SettingsRule() }
                .padding(.top, 14)
                .modifier(SettingsTextsReveal(line: 3))
            }
        }
    }

    private func title(_ line1: String, _ line2: String, revealFrom line: Int = 0) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(line1).foregroundStyle(SettingsPalette.ink).modifier(SettingsTextsReveal(line: line))
            Text(line2).foregroundStyle(SettingsPalette.inkSoft).modifier(SettingsTextsReveal(line: line + 1))
        }
        .font(.system(size: 17, weight: .medium))
        .tracking(-0.17)
        .lineSpacing(2)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func status(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, design: .monospaced))
            .foregroundStyle(SettingsPalette.muted)
            .padding(.top, 12)
    }

    private func keycap(_ key: String) -> some View {
        Text(key)
            .font(.system(size: 13, design: .monospaced))
            .foregroundStyle(SettingsPalette.ink)
            .frame(minWidth: 28, minHeight: 28)
            .padding(.horizontal, 2)
            .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(SettingsPalette.tile))
            .overlay(alignment: .bottom) {
                if !tour.keysPressed {
                    RoundedRectangle(cornerRadius: 7, style: .continuous).fill(.black.opacity(0.35)).frame(height: 2).padding(.horizontal, 3)
                }
            }
            .scaleEffect(tour.keysPressed && !MagnetiteMotion.reduceMotion ? 0.94 : 1)
            .accessibilityHidden(true)
    }
}

/// Quiet text link: muted, ink on hover (primitive).
private struct CoachLink: View {
    let title: String
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(title, action: action)
            .buttonStyle(.plain)
            .font(.system(size: 12))
            .foregroundStyle(isHovered ? SettingsPalette.ink : SettingsPalette.muted)
            .onHover { hovering in withAnimation(MagnetiteMotion.primitive) { isHovered = hovering } }
            .focusEffectDisabled()
    }
}

extension AnyTransition {
    /// Coach card entrance: grows from the notch edge it points at (scale .96, anchor top).
    static var onboardingCoach: AnyTransition {
        guard !MagnetiteMotion.reduceMotion else { return .opacity }
        return .opacity.combined(with: .scale(scale: 0.96, anchor: .top))
    }
}
