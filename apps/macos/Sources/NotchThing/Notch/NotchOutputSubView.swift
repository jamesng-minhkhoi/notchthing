import SwiftUI

struct NotchOutputSubView: View {
    @Environment(\.notchStyle) private var look
    let playback: PlaybackEngine
    let onDone: () -> Void

    @State private var devices: [AudioOutputDevice] = []
    @State private var isEditingCustom = false
    @State private var customMinutes = "45"
    @State private var numberPopScale: CGFloat = 1
    @State private var numberPopY: CGFloat = 0
    @State private var numberPopBlur: CGFloat = 0
    @Namespace private var speedNS
    @Namespace private var sleepNS
    @Namespace private var afterNS

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            outputRow
            speedRow
            sleepRow
            afterTrackRow
        }
        .focusEffectDisabled()
        .onAppear { devices = AudioOutputSwitcher.availableOutputDevices() }
        .onChange(of: playback.activeSubView) { _, subview in
            if subview == .output { devices = AudioOutputSwitcher.availableOutputDevices() }
        }
    }

    private var outputRow: some View {
        HStack {
            Text("Output").font(MagnetiteFont.rowSub).foregroundStyle(look.sub)
            Spacer()
            Menu {
                ForEach(devices) { dev in
                    Button {
                        AudioOutputSwitcher.setDefaultOutputDevice(dev.id)
                        devices = AudioOutputSwitcher.availableOutputDevices()
                    } label: {
                        if dev.isDefault { Label(dev.name, systemImage: "checkmark") } else { Text(dev.name) }
                    }
                }
            } label: {
                Text(devices.first(where: \.isDefault)?.name ?? "System Default")
                    .font(MagnetiteFont.rowTitle)
                    .foregroundStyle(look.ink)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .menuStyle(.borderlessButton)
            .frame(maxWidth: 210, alignment: .trailing)
        }
    }

    private var speedRow: some View {
        HStack {
            Text("Speed").font(MagnetiteFont.rowSub).foregroundStyle(look.sub)
            Spacer()
            HStack(spacing: 2) {
                ForEach([0.75, 1.0, 1.25, 1.5], id: \.self) { rate in
                    let isSelected = playback.playbackSpeed == rate
                    let label = rate == 1.0 ? "1×" : "\(rate)×"
                    Button {
                        withAnimation(MagnetiteMotion.snap) { playback.setSpeed(rate) }
                    } label: {
                        Text(label)
                            .font(MagnetiteFont.chip.weight(isSelected ? .semibold : .regular))
                            .foregroundStyle(isSelected ? look.ink : look.sub)
                            .frame(width: 52, height: 24)
                            .contentShape(Capsule())
                            .background {
                                if isSelected {
                                    Capsule(style: .continuous)
                                        .fill(look.wash(0.16))
                                        .overlay(Capsule(style: .continuous).strokeBorder(look.wash(0.14), lineWidth: 0.5))
                                        .matchedGeometryEffect(id: "speedThumb", in: speedNS)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .disabled(!playback.supportsSpeedControl)
                }
            }
            .padding(2)
            .background(Capsule(style: .continuous).fill(look.wash(0.05)))
            .overlay(Capsule(style: .continuous).strokeBorder(look.wash(0.08), lineWidth: 0.5))
            .opacity(playback.supportsSpeedControl ? 1.0 : 0.42)
        }
    }

    private var sleepRow: some View {
        HStack {
            Text("Sleep").font(MagnetiteFont.rowSub).foregroundStyle(look.sub)
            if !isEditingCustom, let left = playback.sleepTimerRemaining {
                Text("\(Int(ceil(left / 60))) min left")
                    .font(MagnetiteFont.rowSub.monospacedDigit())
                    .foregroundStyle(look.ink)
            }
            Spacer()
            if isEditingCustom {
                customSleepTrack
            } else {
                HStack(spacing: 2) {
                    let chosen = playback.sleepTimerMinutes
                    let isCustom = chosen != nil && chosen != 15 && chosen != 30
                    segment("Off", selected: chosen == nil, in: sleepNS) {
                        playback.setSleepTimer(minutes: nil)
                    }
                    segment("15m", selected: chosen == 15, in: sleepNS) {
                        playback.setSleepTimer(minutes: 15)
                    }
                    segment("30m", selected: chosen == 30, in: sleepNS) {
                        playback.setSleepTimer(minutes: 30)
                    }
                    segment(isCustom ? "\(chosen ?? 0)m" : "Custom", selected: isCustom, in: sleepNS) {
                        withAnimation(MagnetiteMotion.primitive) { isEditingCustom = true }
                    }
                }
                .padding(2)
                .background(Capsule(style: .continuous).fill(look.wash(0.05)))
                .overlay(Capsule(style: .continuous).strokeBorder(look.wash(0.08), lineWidth: 0.5))
            }
        }
    }

    private var afterTrackRow: some View {
        HStack {
            Text("When it ends").font(MagnetiteFont.rowSub).foregroundStyle(look.sub)
            Spacer()
            HStack(spacing: 2) {
                ForEach(AfterTrack.allCases, id: \.self) { choice in
                    segment(choice.rawValue, selected: playback.afterTrack == choice, in: afterNS) { playback.afterTrack = choice }
                }
            }
            .padding(2)
            .background(Capsule(style: .continuous).fill(look.wash(0.05)))
            .overlay(Capsule(style: .continuous).strokeBorder(look.wash(0.08), lineWidth: 0.5))
        }
    }

    private var customSleepTrack: some View {
        HStack(spacing: 4) {
            HStack(spacing: 4) {
                trackMiniButton("minus", label: "Decrease sleep timer by 5 minutes") { stepCustomMinutes(by: -5) }
                HStack(spacing: 1) {
                    TextField("45", text: $customMinutes)
                        .textFieldStyle(.plain)
                        .font(MagnetiteFont.chip.weight(.semibold).monospacedDigit())
                        .foregroundStyle(look.ink)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 28)
                        .offset(y: numberPopY)
                        .scaleEffect(numberPopScale)
                        .blur(radius: numberPopBlur)
                        .onChange(of: customMinutes) { _, _ in triggerNumberPopIn() }
                        .onSubmit { applyCustomTimer() }
                    Text("m")
                        .font(MagnetiteFont.caption)
                        .foregroundStyle(look.sub)
                }
                trackMiniButton("plus", label: "Increase sleep timer by 5 minutes") { stepCustomMinutes(by: 5) }
            }
            Spacer(minLength: 4)
            Rectangle().fill(look.wash(0.12)).frame(width: 1, height: 14)
            HStack(spacing: 4) {
                trackMiniButton("checkmark", label: "Apply custom sleep timer", emphasized: true) { applyCustomTimer() }
                trackMiniButton("xmark", label: "Cancel custom sleep timer") {
                    withAnimation(MagnetiteMotion.primitive) { isEditingCustom = false }
                }
            }
        }
        .padding(.horizontal, 3)
        .frame(width: 218, height: 28)
        .background(Capsule(style: .continuous).fill(look.wash(0.06)))
        .overlay(Capsule(style: .continuous).strokeBorder(look.wash(0.14), lineWidth: 0.5))
    }

    private func segment(_ label: String, selected: Bool, in thumb: Namespace.ID, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(MagnetiteMotion.snap) { action() }
        } label: {
            Text(label)
                .font(MagnetiteFont.chip.weight(selected ? .semibold : .regular))
                .foregroundStyle(selected ? look.ink : look.sub)
                .frame(width: 52, height: 24)
                .contentShape(Capsule())
                .background {
                    if selected {
                        Capsule(style: .continuous)
                            .fill(look.wash(0.16))
                            .overlay(Capsule(style: .continuous).strokeBorder(look.wash(0.14), lineWidth: 0.5))
                            .matchedGeometryEffect(id: "thumb", in: thumb)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func trackMiniButton(
        _ symbol: String,
        label: String,
        emphasized: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 10, weight: emphasized ? .bold : .semibold))
                .foregroundStyle(look.ink)
                .frame(width: 22, height: 22)
                .background(Circle().fill(look.wash(emphasized ? 0.20 : 0.08)))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func stepCustomMinutes(by delta: Int) {
        let cur = Int(customMinutes.trimmingCharacters(in: .whitespaces)) ?? 45
        let next = max(1, min(480, cur + delta))
        customMinutes = "\(next)"
    }

    private func triggerNumberPopIn() {
        guard !MagnetiteMotion.reduceMotion else { return }
        numberPopY = 6
        numberPopScale = 0.72
        numberPopBlur = 1.6
        withAnimation(.spring(response: 0.26, dampingFraction: 0.72)) {
            numberPopY = 0
            numberPopScale = 1.0
            numberPopBlur = 0
        }
    }

    private func applyCustomTimer() {
        if let mins = Int(customMinutes.trimmingCharacters(in: .whitespaces)), mins > 0 {
            playback.setSleepTimer(minutes: min(mins, 480))
        }
        withAnimation(MagnetiteMotion.primitive) { isEditingCustom = false }
    }
}
