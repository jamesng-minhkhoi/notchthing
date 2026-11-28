# Build & Verification Specification: Notch Music Player

**Target Platform:** macOS 14.2+ (Sonoma and later) · **Stack:** Swift 6, SwiftUI, AppKit (`NSPanel`), SwiftData, `AVFoundation`, `WebKit` (`WKWebView`), `MediaPlayer`.

---

## 1. Locked Architectural Decisions (Zero Cognitive Debt Defaults)

| Decision | Locked Choice | Rationale (Pros / Cons) |
|---|---|---|
| **Tech Stack & OS** | Native Swift + SwiftUI + AppKit (`NSPanel`), macOS 14.2+ | **Pros:** True notch bezel integration, low idle RAM (<120 MB), SwiftData persistence, native gestures & media keys. **Cons:** Drops macOS 13 Ventura (<10% active indie Mac audience). |
| **Notch Expand Trigger** | **200ms hover intent delay** + **0ms instant expand on drag-over** + **click toggle** | **Pros:** Prevents accidental flashing when mousing across the menu bar (0ms problem), while still feeling effortless without requiring a click every time. |
| **Library Overlay (`⌘K`)** | **Centered Spotlight-style floating `NSPanel`** | **Pros:** Matches Raycast/Spotlight muscle memory at eye level, keeps the notch ultra-minimal (`410pt`), dismisses cleanly with `Esc` or click-outside. |
| **Audio Visualizer** | **Real FFT (`AVAudioEngine` tap) for local files + smooth reactive simulated motion for streaming (`WKWebView`/Spotify)** | **Pros:** **Zero OS audio-capture permission prompts** on first launch; never breaks if user denies Screen/System Audio Recording permission. CoreAudio Process Tap (`AudioHardwareCreateProcessTap`) can be added later as an optional Pro toggle. |
| **Streaming Playback** | **Hybrid `PlaybackAdapter` protocol** (Local `AVPlayer`, YouTube/SoundCloud `WKWebView` official embed, Spotify Desktop App AppleScript/URI bridge + oEmbed fallback) | **Pros:** Safe for commercial direct-download distribution, zero CLI dependencies for users. **Gated on 1-week spike** for `WKWebView` background audio & RAM. |

---

## 2. Visual, Primitive & Motion Contract (Mandatory Verification Baseline)

All UI builds and audits **must** verify against these locked contract documents (any deviation is a `FAIL` unless explicitly approved):
- **Design System & Primitive Matrix:** [design-system.md](design-system.md) — Magnetite Obsidian (`#050507 -> #0D0E12`), `#EDEDEF` Silver Mist, `#8E8E93`, `12%` artwork-adaptive glow, `SF Pro` / `SF Mono`, `4pt` spacing grid, concentric radii (`13pt` art -> `24pt` HUD), Combo A components (`410pt` HUD, `4->7pt` Precision Pill Scrub, 4-Bar Equalizer, borderless `30pt` SF Symbol halos, Underline Tabs, Clean 2-Line Rows), and Apple Native Restraint primitive states.
- **Motion & `transitions.dev` Contract:** [motion-system.md](motion-system.md) — **Fluid Elastic** (`stiffness: 260, damping: 22`) notch morph, **Silk Apple Crossfade** (`spring(0.24, 0.92)`) for primitive controls, **Jiggicons-style** hover/tap micro-animations, **Crisp Pop-In (`260ms`)** keystroke typing, and all **18 `transitions.dev` patterns** mapped 1:1 to their target components.
- **Wireframes & Assets:** [wireframes.md](wireframes.md) and SVG baselines ([app-icon.svg](../assets/app-icon.svg), [menubar-icon.svg](../assets/menubar-icon.svg), [empty-notch-drop.svg](../assets/empty-notch-drop.svg)).

---

## 3. Verification & Test Guidelines (By Proof Rung)

Every feature built must pass these concrete verification gates before being marked complete:

### A. Unit & Persistence (`declared` -> `connected`)
- **URL Parser & Classifier:** Unit tests verify YouTube (`watch?v=`, `youtu.be/`, `playlist?list=`), Spotify (`open.spotify.com/track|album|playlist/`), and SoundCloud (`soundcloud.com/artist/track|sets/`) URLs classify correctly, and invalid/unsupported URLs return typed rejection errors.
- **SwiftData Library & Bookmarks:** Unit tests verify CRUD for `Track`, `Folder`, `Tag`; security-scoped bookmark resolution for local files; missing-file detection when a local file is moved/deleted; JSON & M3U export/import round-trip without data loss.
- **Freemium Gate:** Unit tests verify Free tier enforces the 35-track cap cleanly and Pro license state unlocks unlimited tracks, folders, tags, lyrics, floating mode, and backup export.

### B. Interactive & UI Verification (`rendered` -> `interactive`)
- **Notch & Multi-Display Geometry (`device`):**
  - Verify on built-in notched MacBook display: collapsed wings align flush with notch without overlapping menu bar items or Apple menu.
  - Verify on external non-notched monitor: player renders as top-center floating pill and follows active display focus.
- **Hover Intent & Drag-Over (`interactive`):**
  - Fast mouse pass-through (`< 200ms`) over notch does **not** trigger expansion.
  - Hover `>= 200ms` expands HUD; pointer exit collapses after grace delay.
  - Dragging `.mp3` / URL over notch expands immediately (`0ms`); releasing `< 500ms` files to `Inbox` + shows toast; holding `>= 500ms` reveals folder pills.
- **Gestures & Scrubbing (`interactive`):**
  - Two-finger swipe left/right triggers Next/Prev once per gesture (debounced).
  - Bottom-edge scrub updates playback position and displays live timestamp without jitter.
- **Spotlight Library (`⌘K`) (`interactive`):**
  - `⌘K` opens centered overlay; typing filters by title, artist, folder, tag, and source in `< 50ms` for 500+ tracks; `↑/↓` + `Enter` plays selected track; `Esc` dismisses.

### C. Playback, Licensing & System Integration (`connected` -> `failure-tested` -> `device` -> `production`)
- **Playback Spike Gate (20-URL soak test):**
  - Drop 20 real YouTube URLs, 20 SoundCloud URLs, 10 Spotify URLs, and 10 local files (`.mp3`, `.m4a`, `.wav`, `.flac`).
  - Verify metadata (title, artist, artwork) resolves and audio plays while the notch is **collapsed**.
- **System Integration & Dual-Mode Now Playing:**
  - Verify hardware Play/Pause/Next/Prev media keys control active track via `MPRemoteCommandCenter` and artwork/title appear in macOS Control Center (`MPNowPlayingInfoCenter`).
  - Verify CoreAudio system default output switcher (`AudioObjectSetPropertyData`) moves local, `WKWebView`, and Spotify audio to AirPods/External DAC.
  - Verify Dual-Mode Now Playing ignores self-originating `WKWebView`/Spotify-stash events and yields external playback when starting a stashed track (test `MRMediaRemote` behavior on macOS 15.4+ / 26+).
- **Failure, Offline & Licensing Modes (`failure-tested`):**
  - Disconnect Wi-Fi: local files continue playing; streaming rows show `48%` opacity + `wifi.slash` without crashing; Pro offline grace (`30`-day soft check) remains unlocked.
  - Move a local `.mp3` on disk: same-volume moves auto-resolve; missing/trashed files show `"File moved · Local"` + `[Locate…]`; external volume/iCloud offline files label distinctly.
  - Hit `35/35` Free cap: track #36 triggers non-blocking toast without losing clipboard URL; Pro downgrade keeps existing tracks/folders/export readable.
- **Accessibility & Sparkle (`device` -> `production`):**
  - Verify `Reduce Motion` degrades all springs/dissolves/pop-ins to `150ms` crossfades; `Reduce Transparency` uses opaque `#050507`/`#0C0C10` surfaces; VoiceOver & keyboard-only flows work end-to-end.
  - Verify Sparkle 2 EdDSA `appcast.xml` (`minimumSystemVersion 14.2`) never interrupts active playback.
- **Resource Budget (`device`):**
  - Measure via Xcode Instruments: idle collapsed RAM `<= 120 MB` (local/idle) and `<= 250 MB` (active `WKWebView`), idle CPU `< 2%`, 60/120fps morph & scroll.
