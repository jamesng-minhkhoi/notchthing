import SwiftUI
import WebKit

struct WebPlayerHostView: NSViewRepresentable {
    let webView: WKWebView

    func makeNSView(context: Context) -> NSView {
        let container = NSView()
        attach(webView, to: container)
        return container
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        if webView.superview !== nsView {
            attach(webView, to: nsView)
        }
    }

    private func attach(_ wv: WKWebView, to container: NSView) {
        wv.removeFromSuperview()
        wv.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(wv)
        NSLayoutConstraint.activate([
            wv.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            wv.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            wv.topAnchor.constraint(equalTo: container.topAnchor),
            wv.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
    }
}

struct NotchLyricsSubView: View {
    let title: String
    let isPro: Bool
    let onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: MagnetiteSpace.s2) {
            HStack {
                Text("Lyrics · \(title)")
                    .font(MagnetiteFont.rowSub)
                    .foregroundStyle(MagnetiteColor.textSecondary)
                Spacer()
                SoftPillButton(title: "Done", action: onDone)
            }
            Text(isPro ? "No synced lyrics found for this track yet." : "Synced lyrics are a Pro feature.")
                .font(MagnetiteFont.lyricsInactive)
                .foregroundStyle(MagnetiteColor.textSecondary)
                .padding(.vertical, MagnetiteSpace.s3)
        }
    }
}

struct NotchVideoSubView: View {
    let playback: PlaybackEngine
    let onHide: () -> Void

    var body: some View {
        VStack(spacing: MagnetiteSpace.s2) {
            ZStack(alignment: .topTrailing) {
                if let webView = playback.webView {
                    WebPlayerHostView(webView: webView)
                        .frame(height: 185)
                        .clipShape(RoundedRectangle(cornerRadius: MagnetiteRadius.md, style: .continuous))
                } else {
                    RoundedRectangle(cornerRadius: MagnetiteRadius.md, style: .continuous)
                        .fill(Color.black)
                        .frame(height: 185)
                }
                SoftPillButton(title: "Hide Video", action: onHide)
                    .padding(8)
            }
            PrecisionPillScrub(
                elapsed: playback.elapsedSeconds,
                duration: playback.durationSeconds,
                onSeek: { playback.seek(to: $0) }
            )
        }
    }
}

struct NotchOutputToolsPopover: View {
    let playback: PlaybackEngine

    var body: some View {
        VStack(alignment: .leading, spacing: MagnetiteSpace.s2) {
            Text("Output Device")
                .font(MagnetiteFont.rowSub)
                .foregroundStyle(MagnetiteColor.textSecondary)
            ForEach(AudioOutputSwitcher.availableOutputDevices()) { dev in
                Button { AudioOutputSwitcher.setDefaultOutputDevice(dev.id) } label: {
                    HStack {
                        Text(dev.name).font(MagnetiteFont.rowTitle).foregroundStyle(MagnetiteColor.textPrimary)
                        Spacer()
                        if dev.isDefault { Image(systemName: "checkmark").foregroundStyle(MagnetiteColor.textPrimary) }
                    }
                    .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
            }
            Divider().background(MagnetiteColor.borderDivider)
            HStack(spacing: 6) {
                Text("Speed").font(MagnetiteFont.rowSub).foregroundStyle(MagnetiteColor.textSecondary)
                Spacer()
                ForEach([0.75, 1.0, 1.25, 1.5], id: \.self) { rate in
                    SoftPillButton(title: "\(rate)×", isSelected: playback.playbackSpeed == rate) {
                        playback.setSpeed(rate)
                    }
                    .disabled(!playback.supportsSpeedControl)
                }
            }
            HStack(spacing: 6) {
                Text("Sleep").font(MagnetiteFont.rowSub).foregroundStyle(MagnetiteColor.textSecondary)
                Spacer()
                ForEach([15, 30, 60], id: \.self) { mins in
                    SoftPillButton(title: "\(mins)m") { playback.setSleepTimer(minutes: mins) }
                }
            }
        }
        .padding(14)
        .frame(width: 260)
        .background(MagnetiteColor.spotlight)
    }
}

struct DetachedMiniPlayerView: View {
    let playback: PlaybackEngine
    let onNext: () -> Void
    let onDock: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: MagnetiteRadius.md, style: .continuous)
                .fill(Color(red: 20 / 255, green: 20 / 255, blue: 24 / 255))
                .overlay(Image(systemName: "music.note").foregroundStyle(Color.white.opacity(0.24)))
                .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(playback.currentTrack?.title ?? "Idle")
                    .font(MagnetiteFont.rowTitle)
                    .foregroundStyle(MagnetiteColor.textPrimary)
                    .lineLimit(1)
                let el = PrecisionPillScrub.formatTime(playback.elapsedSeconds)
                let dur = PrecisionPillScrub.formatTime(playback.durationSeconds)
                Text("\(el) / \(dur)")
                    .font(MagnetiteFont.timestamp)
                    .foregroundStyle(MagnetiteColor.textSecondary)
            }
            Spacer(minLength: 4)
            IconHaloButton(systemName: playback.isPlaying ? "pause.fill" : "play.fill", label: "Play or Pause", size: 13) {
                playback.togglePlayPause()
            }
            IconHaloButton(systemName: "forward.fill", label: "Next", size: 12) { onNext() }
            IconHaloButton(systemName: "pip.exit", label: "Dock to Notch", size: 12, tint: MagnetiteColor.textSecondary) {
                onDock()
            }
        }
        .padding(.horizontal, 12)
        .frame(width: 260, height: 68)
        .background(MagnetiteColor.spotlight)
        .clipShape(RoundedRectangle(cornerRadius: MagnetiteRadius.overlay, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: MagnetiteRadius.overlay, style: .continuous)
                .strokeBorder(MagnetiteColor.borderRim, lineWidth: 0.5)
        )
    }
}
