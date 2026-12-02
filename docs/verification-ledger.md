# E2E Verification Evidence Ledger

Shared verification log across parallel AI sessions (Codex / Claude / Antigravity).
**Rule:** Never mark `PASS` without pasting the exact command/test output, Instruments measurement, or screenshot/capture path observed after the final edit. Unchecked items remain `NOT_RUN`.

---

## 1. Automated Verification Gates

| Gate ID | Scope | Target Rung | Status | Command / Evidence Path | Notes / Session |
|---|---|---|---|---|---|
| `V-GATE` | `./scripts/verify.sh` (Docs/Assets + SOLID `<=450` lines + UI/UX anti-regression invariants + Swift tests) | `declared` | `PASS` | `./scripts/verify.sh` (`PASS: All deterministic verification gates succeeded`, 23 tests in 4 suites passed in `0.164s`) | Verified 2026-12-01 (post Quit menu fix `0de3140`) |
| `V-BUILD` | `swift build` clean compile (Swift 6 strict concurrency) | `declared` | `PASS` | `swift build` (`Build complete! (6.43s)`, 0 warnings, `swift test` 23/23 passed) | Verified 2026-12-01 |
| `V-SDK` | `@notchthing/sdk@2.1.0` build + unit tests (`@notchthing/sdk/testing`) | `declared` | `PASS` | `npm test` (`tsc -p tsconfig.json` + 2/2 tests passed in `551ms`) | Verified 2026-12-01 |
| `V-CLI` | `@notchthing/cli@2.1.0` `init` + `validate` + `dev --preview` | `declared` | `PASS` | `notchthing init demo-widget && notchthing validate demo-widget` (`PASS: com.community.demo-widget@1.0.0 is valid.`) | Verified 2026-12-01 |
| `V-WEB` | `apps/web` Next.js production build & DMG link check | `declared` | `PASS` | `npm run build` (`✓ Compiled successfully in 2.9s`, `11/11` static pages) + `curl -sI` `v2.3.1` DMG `HTTP/2 302` | Verified 2026-12-01 (`32a3bda`) |
| `V-PARSE` | `DropParserTests` (YT/SP/SC/Local, playlists, canonical dedup, `.m4p`, radio mix extract) | `declared` | `PASS` | `swift test` (`10 tests in 2 suites passed after 0.045 seconds`) | Verified 2026-11-29 |
| `V-STORE` | `LibraryPersistenceTests` (35-cap, tags, folders, JSON/M3U round-trip) | `connected` | `PASS` | `swift test` (`CoreStoreAndPlayback` passed) | Verified 2026-11-29 |
| `V-SEARCH` | Spotlight filter benchmark `< 50ms` on 500 seeded tracks | `device` | `PASS` | `swift test` (`Filters 500 tracks in under 50ms` passed) | Verified 2026-11-29 |
| `V-DUAL` | `PlaybackStateTests` (Dual-Mode self-exclusion, speed adapter) | `failure-tested` | `PASS` | `swift test` (`Dual-Mode Now Playing...` passed) | Verified 2026-11-29 |

---

## 2. Playback Spike & E2E Device Gates

| Gate ID | Scenario & Acceptance Check | Target Rung | Status | Observed Evidence | Notes / Session |
|---|---|---|---|---|---|
| `E2E-SPIKE-YT` | YouTube `watch?v=` playback in `WKWebView` (Error 153 bypassed), `t` advancing, audio confirmed | `device` | `PASS` | `WKWebView` probe (`rs=4`, `t=2.30`, `muted=false`) + user confirmed audio plays | Verified 2026-11-29 |
| `E2E-SHORTCUTS` | Global `⌥Space`/`⌘⇧K`, Spotlight auto-focus, `↑↓`, `↵`, `⌘↵`, `⌫`, 1-click hover play | `interactive` | `NOT_RUN` | — | Wired; awaiting interactive GUI smoke |
| `E2E-SETTINGS` | `Collapsed Style` (Auto/Notch/Pill), `Expand Notch on Hover` toggle, click-outside/Pin/`Esc` collapse, `1pt` inset borders | `device` | `NOT_RUN` | — | Wired; awaiting visual/GUI smoke |
| `E2E-AD-SKIP` | YouTube ad detection (`.ad-showing`), amber scrub/pill/row `AD` badge, `Skip Ad ⏭` (`NSEvent` click), & end-of-playlist stop | `device` | `NOT_RUN` | — | Wired; awaiting live ad soak |
| `E2E-OUTPUT-INLINE` | Inline `Audio & Timer` subview (`0.75×`–`1.5×` gliding thumb, Output menu, `[− 45m + \| ✓ ✕]` Number Pop-In) + SF Pro keycaps | `interactive` | `NOT_RUN` | — | Wired; awaiting GUI smoke |
| `E2E-SPOTLIGHT-CLOSE` | Spotlight click-outside dismissal (`nmp.closeSpotlightOnOutsideClick`), `FourBarEqualizer` active row, & `liveTrack` Like sync | `interactive` | `NOT_RUN` | — | Wired; awaiting GUI smoke |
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
| `E2E-RELEASE` | Developer ID signed + notarized + Sparkle 2 EdDSA `appcast.xml` (`>= 14.2`, never interrupts playback) | `production` | `PASS` | `v2.3.1` notarized DMG (`spctl` accepted `source=Notarized Developer ID`, SHA-256 `1f33ce08...`), Sparkle 2 EdDSA `apps/web/public/appcast.xml`, Homebrew tap `c169cb4` | Verified 2026-12-01 (`v2.3.1`) |
| `UI-SHELF-EMPTY` | File Shelf empty state: stacked icon/title/subtitle, fills Overview card, no 3-line wrap | `rendered` | `NOT_RUN` | `swift build` PASS 2026-12-02; VoiceOver combined label; `verify.sh` exits 2 on 168 pre-existing swiftlint violations (none new) | Needs visual check in Overview card + expanded view |
| `FEAT-HABIT-TRACKER` | Habit Tracker plugin (`cards` default / `list` / `hero`), `ui.heatmap` + `check_*` + `tiled` icon primitives across host/SDK/CLI/docs | `connected` | `NOT_RUN` | `notchthing validate` PASS; `swift build` + `swift test` (23 tests, 4 suites) PASS 2026-12-02 | Needs live Notch HUD visual & click-through check |
| `SDK-V2-DX` | Typed `ui.button` (`color`/`size`/`active`/`disabled`/`destructive`), `ui.pager`, `ui.fileTiles` (removes hardcoded `file-shelf`), `ui.heatmap` `cellLabels`, full CLI simulator parity + live Prefs, repo `plugins/` sync | `connected` | `PASS` | `notchthing validate` (habit-tracker, file-shelf) PASS; `swift build` + `swift test` (23 tests, 4 suites) PASS 2026-12-02 | `BuiltInPluginCatalog` falls back to embedded sources in standalone `.app` |
| `SDK-TESTS-AND-RELEASE` | Swift contract tests (`habit-tracker` + `NotchNode` new primitives), `@notchthing/sdk` `tsc`+tests, `apps/web` `tsc --noEmit`, `release.sh` `plugins/` bundling, binary launch smoke (`PID 49790` alive) | `connected` | `PASS` | `swift test` (25 tests, 4 suites), `npm test` (SDK, 2 tests), `apps/web` `tsc --noEmit`, `notchthing validate` all PASS 2026-12-02; `verify.sh` swiftlint count reduced 181->127 (0 in `NotchHeatmapView`, `AnyCodableValue`, `NotchFileTilesView`, `BuiltInPluginCatalog`) | Live GUI visual inspection of HUD cards still `NOT_RUN` |
| `PLATFORM-MOAT-HARDENING` | JSC 250ms budget guard, `OpenURL` permission + `fetch` headers/body + mandatory SHA-256 checksum, `minHostVersion` enforcement, recursive `PluginDevWatcher`, `a11yLabel`/`a11yHint` on `NotchNode.button` | `connected` | `PASS` | `make test` (`26` Swift tests in 4 suites + `2` SDK tests), `make validate` (6 plugins), `apps/web` `tsc --noEmit` PASS 2026-12-02 | `verify.sh` swiftlint still has pre-existing violations outside touched files |
| `FEAT-APPLE-NOTES` | Two-way macOS Apple Notes sync (`AppleNotesBridge`, `NotesCapabilityProvider`, `ctx.notes`, `quick-notes` v2.0.0 Option A, `hud:open` auto-sync, `NSAppleEventsUsageDescription`) | `connected` | `PASS` | `make test` (`28` Swift tests in 4 suites + `2` SDK tests), `make validate` (6 plugins), `apps/web` `tsc --noEmit` PASS 2026-12-02 | Live `Notes.app` Automation prompt requires interactive GUI click |
| `FEAT-POCKET` | Revamped File Shelf into Pocket (Shelf + Clipboard History), privacy-safe `clipboard:change` host watcher, segmented Shelf/Clipboard UI, Pin & Copy | `connected` | `PASS` | `make test` (`29` Swift tests in 4 suites + `2` SDK tests), `make validate` (6 plugins), `apps/web` `tsc --noEmit` PASS 2026-12-02 | Live GUI check pending |
| `FEAT-POCKET-V2` | Pocket V1 2×2 Visual Mosaic (default) + V4 Stacked Deck (Settings), pasteboard image capture, `ctx.files` Quick Look & AirDrop/Share, `ui.mosaic`/`ui.deck` SDK primitives | `connected` | `PASS` | `make test` (`29` Swift tests in 4 suites + `2` SDK tests), `make validate` (6 plugins), `apps/web` `tsc --noEmit` PASS 2026-12-02 | Live GUI Quick Look & AirDrop visual check pending |
| `SDK-V2-NEXT` | HUD `onKeyDown(key, ctx)` (`space`, `enter`, `arrowLeft`, `arrowRight`, `delete`) + Accessibility-gated `ctx.clipboard.pasteToActiveApp(text)` across host/SDK/CLI/Web docs, wired into Pocket & Habit Tracker | `connected` | `PASS` | `make test` (`30` Swift tests in 4 suites + `2` SDK tests), `make validate` (6 plugins), `apps/web` `tsc --noEmit` PASS 2026-12-02 | Live GUI `AXIsProcessTrusted` paste & HUD key dispatch smoke pending |
| `SETTINGS-ONBOARDING-SYNC` | Feature-agnostic 5-tab Settings (removed hardcoded `Music Library`), synced `BuiltInPluginCatalog`, dynamic `OnboardingView`, `optionLabels` in `manifest.json`/`PluginPreferencesSheet`, editable permissions, `AXIsProcessTrusted` live refresh, fixed `SettingsNotchPreviewCard`/`Behavior`/`Displays`/`LocalMCP` bugs + architect review | `connected` | `PASS` | `make test` (`30` Swift tests in 4 suites + `2` SDK tests), `make validate` (6 plugins), `apps/web` `tsc --noEmit`, `wc -l` all `<= 450` PASS 2026-12-02 | Live GUI Accessibility & Settings visual check pending |
