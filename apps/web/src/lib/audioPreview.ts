// Zero-dependency Web Audio API warm ambient Rhodes/lofi chord synthesizer.
// Strictly user-initiated on explicit Play click; never autoplays.

class AmbientPreviewEngine {
  private ctx: AudioContext | null = null;
  private timer: ReturnType<typeof setInterval> | null = null;
  private chordIndex = 0;

  private ensureContext(): AudioContext | null {
    if (typeof window === "undefined") return null;
    const AudioCtx =
      window.AudioContext ||
      (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
    if (!AudioCtx) return null;
    if (!this.ctx) {
      this.ctx = new AudioCtx();
    }
    if (this.ctx.state === "suspended") {
      void this.ctx.resume();
    }
    return this.ctx;
  }

  private triggerChord(freqs: number[]) {
    const ctx = this.ensureContext();
    if (!ctx) return;

    const now = ctx.currentTime;
    const master = ctx.createGain();
    const filter = ctx.createBiquadFilter();
    filter.type = "lowpass";
    filter.frequency.setValueAtTime(920, now);

    master.gain.setValueAtTime(0.0001, now);
    master.gain.exponentialRampToValueAtTime(0.055, now + 0.16);
    master.gain.exponentialRampToValueAtTime(0.0001, now + 2.15);

    filter.connect(master);
    master.connect(ctx.destination);

    freqs.forEach((freq, idx) => {
      const osc = ctx.createOscillator();
      osc.type = idx === 0 ? "sine" : "triangle";
      osc.frequency.setValueAtTime(freq, now);
      osc.connect(filter);
      osc.start(now);
      osc.stop(now + 2.2);
    });
  }

  start(chords: number[][]) {
    this.stop();
    if (chords.length === 0) return;
    this.chordIndex = 0;
    this.triggerChord(chords[0]);
    this.timer = setInterval(() => {
      this.chordIndex = (this.chordIndex + 1) % chords.length;
      this.triggerChord(chords[this.chordIndex]);
    }, 2250);
  }

  stop() {
    if (this.timer) {
      clearInterval(this.timer);
      this.timer = null;
    }
  }
}

export const ambientPreview = new AmbientPreviewEngine();
