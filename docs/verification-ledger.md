# E2E Verification Evidence Ledger

Shared verification log across parallel AI sessions (Codex / Claude / Antigravity).
**Rule:** Never mark `PASS` without pasting the exact command/test output, Instruments measurement, or screenshot/capture path observed after the final edit. Unchecked items remain `NOT_RUN`.

---

## 1. Automated Verification Gates

| Gate ID | Scope | Target Rung | Status | Command / Evidence Path | Notes / Session |
|---|---|---|---|---|---|
| `V-GATE` | `./scripts/verify.sh` (Docs/Assets + SOLID line/safety + Ontology invariants + SwiftLint) | `declared` | `PASS` | `./scripts/verify.sh` (`0 violations, 0 serious in 23 files`) | Verified 2026-11-29 |
| `V-BUILD` | `swift build` clean compile (Swift 6 strict concurrency) | `declared` | `PASS` | `swift build` (`Build complete! (5.61s)`) | Verified 2026-11-29 |
| `V-PARSE` | `DropParserTests` (YT/SP/SC/Local, playlists, canonical dedup, `.m4p`) | `declared` | `PASS` | `swift test` (`5 tests in Suite "DropParser" passed`) | Verified 2026-11-29 |
| `V-STORE` | `LibraryPersistenceTests` (35-cap, tags, folders, JSON/M3U round-trip) | `connected` | `PASS` | `swift test` (`CoreStoreAndPlayback` passed) | Verified 2026-11-29 |
| `V-SEARCH` | Spotlight filter benchmark `< 50ms` on 500 seeded tracks | `device` | `PASS` | `swift test` (`Filters 500 tracks in under 50ms` passed) | Verified 2026-11-29 |
| `V-DUAL` | `PlaybackStateTests` (Dual-Mode self-exclusion, speed adapter) | `failure-tested` | `PASS` | `swift test` (`Dual-Mode Now Playing...` passed) | Verified 2026-11-29 |

---

## 2. Playback Spike & E2E Device Gates

| Gate ID | Scenario & Acceptance Check | Target Rung | Status | Observed Evidence | Notes / Session |
|---|---|---|---|---|---|
| `E2E-SPIKE-YT` | 20 YouTube URLs play audio in collapsed `NSPanel` (incl. `baseURL`/`WKURLSchemeHandler` origin check for Error 150/153); `play.rectangle` toggles `410×231pt` video & back | `device` | `NOT_RUN` | — | Requires interactive GUI/network soak |
| `E2E-SPIKE-SC` | 20 SoundCloud URLs play audio in collapsed `NSPanel`; Go+ preview/restricted fallback works | `device` | `NOT_RUN` | — | Requires interactive GUI/network soak |
| `E2E-SPIKE-SP` | 10 Spotify URLs resolve oEmbed + play via Spotify Desktop bridge (and `30s` fallback w/o app) | `device` | `NOT_RUN` | — | Requires Spotify Desktop + GUI test |
| `E2E-SPIKE-LOCAL` | 10 local files (`.mp3`, `.m4a`, `.wav`, `.flac`) play via `AVPlayer` + real FFT 4-bar eq | `device` | `NOT_RUN` | — | Requires local audio fixtures + GUI |
| `E2E-MR` | External Now Playing mirroring tested on current macOS (`MRMediaRemote` vs Apple Music/Spotify) | `device` | `NOT_RUN` | — | Requires active external player |
| `E2E-NOTCH` | `32pt` notch flush alignment (no menu bar overlap) + `180×30pt` external pill + `200ms` hover intent | `device` | `NOT_RUN` | — | Requires visual screen inspection |
| `E2E-DROP` | `< 500ms` quick drop (`Added to Inbox` toast), `>= 500ms` Folder Hold pills, `⌘⇧V`, batch & playlist drops | `interactive` | `NOT_RUN` | — | Requires GUI drag-drop test |
| `E2E-SCRUB` | Precision Pill Scrub (`4→7pt`), two-finger swipe skip, CoreAudio output switch, media keys | `device` | `NOT_RUN` | — | Requires interactive GUI + audio hardware |
| `E2E-FAIL` | Wi-Fi off (`48%` + `wifi.slash`), moved file (`Locate…`), `35/35` cap toast, `⌫` smoky dissolve + `⌘Z` Undo | `failure-tested` | `NOT_RUN` | — | Unit-tested cap; GUI offline/locate pending |
| `E2E-A11Y` | `Reduce Motion` (`150ms` crossfades), `Reduce Transparency` (opaque surfaces), VoiceOver & keyboard parity | `device` | `NOT_RUN` | — | Code guards wired; VoiceOver audit pending |
| `E2E-PERF` | Instruments: `<= 120 MB` idle RAM, `<= 250 MB` active `WKWebView` RAM, `< 2%` idle CPU, 60/120fps | `device` | `NOT_RUN` | Launch smoke: `NotchPlayer` PID 95172 ran at `78560 KB` (~76.7 MB) RSS | Full Instruments WKWebView/FPS soak pending |
| `E2E-RELEASE` | Developer ID signed + notarized + Sparkle 2 EdDSA `appcast.xml` (`>= 14.2`, never interrupts playback) | `production` | `NOT_RUN` | — | Pending Developer ID & Sparkle feed |
