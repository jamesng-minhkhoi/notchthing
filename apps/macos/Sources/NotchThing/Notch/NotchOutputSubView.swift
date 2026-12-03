import SwiftUI

struct NotchOutputSubView: View {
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

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            outputRow
            speedRow
            sleepRow
            stopAfterTrackRow
        }
        .focusEffectDisabled()
        .onAppear { devices = AudioOutputSwitcher.availableOutputDevices() }
        .onChange(of: playback.activeSubView) { _, subview in
            if subview == .output { devices = AudioOutputSwitcher.availableOutputDevices() }
        }
    }

    private var outputRow: some View {
        HStack {
            Text("Output").font(MagnetiteFont.rowSub).foregroundStyle(MagnetiteColor.textSecondary)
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
                    .foregroundStyle(MagnetiteColor.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .menuStyle(.borderlessButton)
            .frame(maxWidth: 210, alignment: .trailing)
        }
    }

    private var speedRow: some View {
        HStack {
            Text("Speed").font(MagnetiteFont.rowSub).foregroundStyle(MagnetiteColor.textSecondary)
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
                            .foregroundStyle(isSelected ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
                            .frame(width: 52, height: 24)
                            .contentShape(Capsule())
                            .background {
                                if isSelected {
                                    Capsule(style: .continuous)
                                        .fill(Color.white.opacity(0.16))
                                        .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(0.14), lineWidth: 0.5))
                                        .matchedGeometryEffect(id: "speedThumb", in: speedNS)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .disabled(!playback.supportsSpeedControl)
                }
            }
            .padding(2)
            .background(Capsule(style: .continuous).fill(Color.white.opacity(0.05)))
            .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5))
            .opacity(playback.supportsSpeedControl ? 1.0 : 0.42)
        }
    }

    private var sleepRow: some View {
        HStack {
            Text("Sleep").font(MagnetiteFont.rowSub).foregroundStyle(MagnetiteColor.textSecondary)
            Spacer()
            if isEditingCustom {
                customSleepTrack
            } else {
                HStack(spacing: 2) {
                    let activeMins = playback.sleepTimerRemaining.map { Int(ceil($0 / 60)) }
                    let isOff = playback.sleepTimerRemaining == nil
                    let isCustom = activeMins != nil && activeMins != 15 && activeMins != 30
                    sleepSegment(label: "Off", selected: isOff) {
                        playback.setSleepTimer(minutes: nil)
                    }
                    sleepSegment(label: "15m", selected: activeMins == 15) {
                        playback.setSleepTimer(minutes: 15)
                    }
                    sleepSegment(label: "30m", selected: activeMins == 30) {
                        playback.setSleepTimer(minutes: 30)
                    }
                    sleepSegment(label: isCustom ? "\(activeMins ?? 0)m" : "Custom", selected: isCustom) {
                        withAnimation(MagnetiteMotion.primitive) { isEditingCustom = true }
                    }
                }
                .padding(2)
                .background(Capsule(style: .continuous).fill(Color.white.opacity(0.05)))
                .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5))
            }
        }
    }

    private var stopAfterTrackRow: some View {
        HStack {
            Text("Stop after current track")
                .font(MagnetiteFont.rowSub)
                .foregroundStyle(MagnetiteColor.textSecondary)
            Spacer()
            Toggle(
                "Stop after current track",
                isOn: Binding(
                    get: { playback.stopAfterCurrentTrack },
                    set: { playback.setStopAfterCurrentTrack($0) }
                )
            )
            .labelsHidden()
            .toggleStyle(.switch)
            .controlSize(.mini)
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
                        .foregroundStyle(MagnetiteColor.textPrimary)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 28)
                        .offset(y: numberPopY)
                        .scaleEffect(numberPopScale)
                        .blur(radius: numberPopBlur)
                        .onChange(of: customMinutes) { _, _ in triggerNumberPopIn() }
                        .onSubmit { applyCustomTimer() }
                    Text("m")
                        .font(MagnetiteFont.caption)
                        .foregroundStyle(MagnetiteColor.textSecondary)
                }
                trackMiniButton("plus", label: "Increase sleep timer by 5 minutes") { stepCustomMinutes(by: 5) }
            }
            Spacer(minLength: 4)
            Rectangle().fill(Color.white.opacity(0.12)).frame(width: 1, height: 14)
            HStack(spacing: 4) {
                trackMiniButton("checkmark", label: "Apply custom sleep timer", emphasized: true) { applyCustomTimer() }
                trackMiniButton("xmark", label: "Cancel custom sleep timer") {
                    withAnimation(MagnetiteMotion.primitive) { isEditingCustom = false }
                }
            }
        }
        .padding(.horizontal, 3)
        .frame(width: 218, height: 28)
        .background(Capsule(style: .continuous).fill(Color.white.opacity(0.06)))
        .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(0.14), lineWidth: 0.5))
    }

    private func sleepSegment(label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(MagnetiteMotion.snap) { action() }
        } label: {
            Text(label)
                .font(MagnetiteFont.chip.weight(selected ? .semibold : .regular))
                .foregroundStyle(selected ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
                .frame(width: 52, height: 24)
                .contentShape(Capsule())
                .background {
                    if selected {
                        Capsule(style: .continuous)
                            .fill(Color.white.opacity(0.16))
                            .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(0.14), lineWidth: 0.5))
                            .matchedGeometryEffect(id: "sleepThumb", in: sleepNS)
                    }
                }
        }
        .buttonStyle(.plain)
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
                .foregroundStyle(MagnetiteColor.textPrimary)
                .frame(width: 22, height: 22)
                .background(Circle().fill(Color.white.opacity(emphasized ? 0.20 : 0.08)))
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
