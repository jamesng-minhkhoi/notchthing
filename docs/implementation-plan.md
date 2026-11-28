# Implementation & E2E Verification Plan (Parallel-Session Ready)

**How any AI session (Codex / Claude / Antigravity) works from this plan:**
1. Read [ui-ontology.md](ui-ontology.md) + [design-system.md](design-system.md) + [motion-system.md](motion-system.md) before touching UI.
2. Read [prd.md](prd.md) + [build-spec.md](build-spec.md) before touching Core/Platform logic.
3. Claim **one Lane** at a time, only edit files owned by that Lane, and record every test/device proof in [verification-ledger.md](verification-ledger.md).
4. Follow `ponytail` discipline: smallest complete implementation, native macOS 14.2+ APIs first, zero speculative abstractions.
5. Run `./scripts/verify.sh` (also enforced by `.githooks/pre-commit`) before every commit.

---

## Phase 0: Sequential Foundation & 1-Week Playback Spike (Must Run First)

**Goal:** Prove the risky platform assumptions before building full UI.
**Owned files:** `Package.swift`, `Sources/NotchPlayer/Core/TrackModels.swift`, `Sources/NotchPlayer/Core/DropParser.swift`, `Tests/NotchPlayerTests/DropParserTests.swift`.

1. Scaffold SwiftPM (`macOS 14.2+`, Swift 6, `.defaultIsolation(MainActor.self)`) + Swift Testing target.
2. Implement `TrackRecord`, `FolderRecord` (SwiftData), `TrackSource`, `ParsedDrop`, and `DropParser` (YouTube, Spotify, SoundCloud, Local audio, playlists, canonical URL normalization).
3. Run minimal `NSPanel` + `WKWebView` + `AVPlayer` spike:
   - Verify YouTube & SoundCloud audio plays in a **collapsed** `NSPanel` across 20 real URLs per source (explicitly testing YouTube `baseURL` / `WKURLSchemeHandler` origin to avoid Error `150`/`153`).
   - Verify Spotify Desktop AppleScript/`spotify:` URI bridge + `30s` embed fallback.
   - Verify external Now Playing detection behavior on current macOS (`MRMediaRemote` vs Apple Music/Spotify ScriptingBridge).
4. **Exit Gate:** `swift test` passes + spike results logged in [verification-ledger.md](verification-ledger.md).

---

## Phase 1: Parallel Implementation Lanes (Run Simultaneously After Phase 0)

### Lane A — Core Engine, Persistence & Licensing
**Owned directory:** `Sources/NotchPlayer/Core/`, `Tests/NotchPlayerTests/CoreTests/`
- `MetadataResolver.swift`: `AVURLAsset` ID3/artwork for local files; oEmbed JSON for YouTube/Spotify/SoundCloud; playlist track discovery (`Import All` / `Top 25` / `RD...` cap).
- `BookmarkStore.swift`: Persistent `URL.bookmarkData`, same-volume auto-resolve, `Locate…` relink, offline volume/iCloud/TCC detection, `.m4p` DRM rejection.
- `PlaybackEngine.swift`: Unified `PlaybackAdapter` (Local `AVPlayer` + `AVAudioEngine` FFT, YT/SC `WKWebView`, Spotify bridge), `MPNowPlayingInfoCenter`, `MPRemoteCommandCenter`, Dual-Mode preemption (ignores self-events, only mirrors when `stopped/idle`), CoreAudio system-default output switcher (`AudioObjectSetPropertyData`), speed (`0.5x–2.0x` on Local/YT), sleep timer.
- `LibraryBackup.swift` & `LicenseManager.swift`: JSON + M3U export/import; Free `35`-track cap, signed Pro key activation, `30`-day offline grace, non-destructive downgrade.

### Lane B — Notch Windowing, HUD & Gestures
**Owned directory:** `Sources/NotchPlayer/Notch/`, `Sources/NotchPlayer/DesignSystem/`
- `DesignTokens.swift`: Exact tokens from [design-system.md](design-system.md) & [motion-system.md](motion-system.md) (`#050507->#0D0E12`, `#EDEDEF`, `#8E8E93`, `4pt` grid, concentric radii, Fluid Elastic `stiffness: 260, damping: 22`, Silk Apple Crossfade `spring(0.24, 0.92)`, Reduce Motion / Reduce Transparency guards).
- `NotchPanelController.swift`: `.nonactivatingPanel`, `.borderless`, `.fullScreenAuxiliary`; notched Mac `auxiliaryTopLeftArea`/`RightArea` (`32pt`) vs non-notched/external pill (`180×30pt`); `200ms` hover intent, `0ms` drag-over, `280ms` collapse grace; active-focus / cursor-drag display routing; two-finger swipe (`deltaX > 24pt`).
- `NotchHUDView.swift`: `matchedGeometryEffect` collapsed <-> `410pt` Player-First HUD; `4→7pt` Precision Pill Scrub; 4-bar Hybrid Equalizer; borderless `30pt` Jiggicons halos + `icon-swap` + `like-button`; `surface.hudVideo` (`410×231pt`), `surface.hudLyrics`, `surface.hudOutputTools` (`dropdown-menu-morph`); `surface.dropToast` (`300×52pt`), `surface.folderHold` (`>= 500ms`, `avatar-group-hover`), `surface.playlistPrompt`, `surface.duplicatePrompt`; `surface.miniPlayer` (`260×68pt`, Pro, bounds-clamped).

### Lane C — Spotlight (`⌘K`), Menu Bar, Onboarding & Settings
**Owned directory:** `Sources/NotchPlayer/Spotlight/`, `Sources/NotchPlayer/App/`
- `SpotlightPanelController.swift` & `SpotlightLibraryView.swift`: Centered `560×440pt` `NSPanel`, `motion.overlay`; `comp.textInput` (`number-pop-in` `260ms` typing, `input-clear-with-dissolve` `×`, `< 50ms` filter on 500+ tracks); `tabs-sliding` underline tabs; Clean 2-line rows (`comp.trackRow` + `comp.queueRow` `to-do-reorder`); `delete-with-smoky-dissolve` + `3s` `⌘Z` Undo; Empty (`empty-notch-drop.svg` + `texts-reveal`), Missing File (`Locate…`), Offline (`48%` + `wifi.slash`), `35/35` Cap footer (`get-pro-button`).
- `MenuBarController.swift`, `OnboardingView.swift`, `SettingsView.swift`, `SparkleUpdater.swift`: `menubar-icon.svg` drop target, `⌘⇧V` global hotkey, `SMAppService` Launch at Login, opt-in telemetry toggle, Sparkle 2 EdDSA (`minimumSystemVersion 14.2`, never interrupts playback).

---

## Phase 2: Integration & Full E2E Verification Loop

Run after Lanes A, B, and C merge:

1. **Automated Suite (`swift test`):**
   - `DropParserTests` (all URL variants, playlists, `RD...` mixes, canonical dedup, `.m4p`/unsupported rejection).
   - `LibraryPersistenceTests` (SwiftData CRUD, 35-track Free cap, non-destructive Pro downgrade, JSON/M3U round-trip, `< 50ms` search benchmark on 500 seeded tracks).
   - `PlaybackStateTests` (Dual-Mode self-exclusion, preemption, queue auto-advance, speed adapter availability).
2. **E2E UI & Device Verification (Interactive Checklist in [verification-ledger.md](verification-ledger.md)):**
   - **Notch & Multi-Display:** Verify `32pt` notch flush alignment + external `180×30pt` pill + cursor-drag screen switch + mini-player unplug clamping.
   - **Drag-Drop E2E:** `< 500ms` drop -> `Inbox` toast; `>= 500ms` hold -> Folder pills; `⌘⇧V` paste; batch folder drop; playlist prompt; duplicate prompt.
   - **Playback Soak (Real URLs):** Play 10+ local, YouTube, SoundCloud, and Spotify items collapsed; toggle YT `16:9` video; switch CoreAudio output; test hardware media keys; verify offline Wi-Fi off + moved-file `Locate…`.
   - **Motion & Accessibility:** Verify `Reduce Motion`, `Reduce Transparency`, and VoiceOver labels/adjustable scrub.
   - **Instruments Resource Gate:** Verify `<= 120 MB` idle RAM, `<= 250 MB` active `WKWebView` RAM, `< 2%` idle CPU, 60/120fps HUD morph.
