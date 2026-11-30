# PRD: Notch Music Player (Working Title)

**Status:** `READY_WITH_CONDITIONS` — Core notch windowing (`410pt` Player-First HUD), Centered Spotlight (`⌘K`) library, local playback, and `0.5s` drag-drop UX are build-ready and aligned with [design-system.md](design-system.md), [motion-system.md](motion-system.md), [wireframes.md](wireframes.md), and [build-spec.md](build-spec.md). **Gating conditions before beta/release:** (1) 1-week technical spike on `WKWebView` background audio/RAM & Spotify bridge; (2) macOS 15.4+ `MRMediaRemote` external Now Playing fallback verification; (3) Founder lock on licensing/MoR provider, Pro price (`$12–$19`), bundle ID, and opt-in telemetry mechanism.

---

## Problem

Listeners frequently discover tracks, mixes, and audio files across YouTube, SoundCloud, Spotify, and local Finder folders, but have no lightweight, unified macOS surface to stash, organize, and play them on demand (`unverified`, founder observation, 2026-11-29). Existing notch apps either act as external Now Playing remotes (Magnetite, DynamicIsland, Notchy) or bundle unrelated productivity widgets like calendars, notes, and generic file shelves (NotchNook, Cove, TopNotch) (`attributed`, user competitor review, 2026-11-29).

---

## Who and Jobs

- **Multitasking Mac users (knowledge workers, creatives, developers):** Drag a track URL or audio file onto the top of the screen (or paste via global hotkey) without breaking flow, organize it with folders/tags in Spotlight (`⌘K`), and play it from a tactile notch HUD — *daily / multiple times per session* — claim: `unverified` (founder hypothesis, 2026-11-29).
- **Multi-display / external-monitor Mac users:** Keep the same drop target, player HUD, and library accessible at the top center of whichever display is active, or detach a floating mini-player — *daily* — claim: `inferred` (multi-monitor utility pattern, requires beta validation).

---

## Requirements

*Proof annotations mark `(current -> launch gate)` on the ontology ladder: `declared < rendered < interactive < connected < failure-tested < device < production`.*

### 1. Notch Windowing, Multi-Display & Progressive Disclosure
**Job story:**
When I am working on a notched MacBook, a non-notched Mac, or an external monitor,
I want the player to anchor cleanly at the top center of my screen and keep playback separate from library browsing,
so my music stash is always reachable without cluttering my workspace.

**Acceptance criteria:**
- **Notched display anchor:** On displays with a hardware notch, the collapsed `32pt`-tall player aligns flush with the notch wings (`18×18pt` artwork left, `4-bar` equalizer right) using `auxiliaryTopLeftArea`/`auxiliaryTopRightArea` clearance without overlapping macOS menu bar items (`declared` -> `device`).
- **Non-notched / external display fallback (Free):** On Macs without a notch or on external monitors, the collapsed player renders as a top-center floating pill (`180×30pt`) positioned cleanly without obscuring top-left app menus (`declared` -> `device`).
- **Active display & drag policy:** Default display follows active keyboard focus, switching dynamically to the cursor's screen during active file/URL drags so drop targets stay under the pointer (configurable in Settings: `Active Focus`, `Built-in Only`, `Follow Cursor`) (`declared` -> `device`).
- **Hover intent, drag-over, & collapse grace:** Hovering over the collapsed notch/pill expands the `410pt` HUD after a `200ms` dwell (fast pass-through `< 200ms` is ignored); dragging a supported item over the notch expands immediately (`0ms`). Moving the pointer away when unpinned/not dragging collapses after a `280ms` grace delay (`declared` -> `device`).
- **Two-surface progressive disclosure:** The expanded Notch HUD (`410pt` wide) is strictly **Player-First** (`64×64pt` artwork, title, `Artist · Source`, 4-bar equalizer, transport controls, contextual YouTube video toggle, Lyrics/Output/Library icon halos, and `4→7pt` Precision Pill Scrub). Full library browsing, search, folders, and tags open in a separate **Centered Spotlight Overlay (`560×440pt` max)** via `⌘K` or the Library icon (`list.bullet`) and dismiss via `Esc` or click-outside (`declared` -> `interactive`).
- **Detachable floating mini-player (Pro):** Users can detach the player into an always-on-top `260×68pt` floating mini-player (`44×44pt` art, Play/Pause, Next, `pip.exit` dock button) and snap back to the notch; window bounds clamp automatically on display unplug or Spaces changes (`declared` -> `device`).
- **Fullscreen app behavior:** Configurable preference to remain visible over fullscreen apps or auto-hide (`declared` -> `device`).

### 2. Signature Notch Interactions & Visuals
**Job story:**
When I am listening to music from the notch,
I want fast trackpad/pointer gestures, a calm monochrome equalizer, and optional synced lyrics,
so controlling playback feels effortless and native to the Mac.

**Acceptance criteria:**
- **4-Bar Hybrid Equalizer:** Collapsed notch wing, floating pill, and `410pt` HUD display a monochrome 4-bar equalizer (`#EDEDEF`) driven by real-time `AVAudioEngine` FFT for local files and smooth playback-reactive motion for streaming (`WKWebView`/Spotify) so first launch triggers zero OS audio-capture permission prompts (`declared` -> `device`).
- **Two-finger trackpad swipe:** Swiping left/right with two fingers over the notch skips Next/Previous once per gesture (`deltaX > 24pt`, debounced); configurable on/off in Preferences (`declared` -> `device`).
- **Precision Pill Scrub:** Dragging horizontally along the `4→7pt` Precision Pill Scrub inside the expanded `410pt` HUD (with `16pt` vertical hit area) seeks the active track with live `SF Mono` timestamp preview (`declared` -> `interactive`).
- **Live synced lyrics (Pro):** Expanded HUD swaps in-place to a scrollable synced-lyrics view (`quote.bubble`) highlighting the active line in `#EDEDEF`, falling back to plain lyrics or `"No lyrics found"` (`declared` -> `connected`).

### 3. Drag-and-Drop & Quick-Capture Ingestion
**Job story:**
When I find a song, mix, playlist, or audio file in a browser, Spotify, SoundCloud, or Finder,
I want to drag it onto the notch (or menu bar icon) or press `⌘⇧V`,
so I can stash single tracks or entire playlists in one motion.

**Acceptance criteria:**
- **Supported drop & paste types:** Accepts URLs (`public.url`, `public.utf8-plain-text` matching YouTube, Spotify, SoundCloud track/video/playlist/album/set patterns) and local audio files/folders (`mp3`, `m4a`, `wav`, `flac`, `aac`, `aiff`) (`declared` -> `interactive`).
- **Global hotkeys & menu bar drop:** Configurable global hotkey to toggle the notch HUD, `⌘⇧V` (default) to quick-paste and ingest a clipboard URL, and dragging items onto the menu bar icon (`declared` -> `device`).
- **Quick drop vs. 0.5s folder hold:** Releasing a drag `< 500ms` over the notch (or menu bar icon) immediately files to `Inbox` and shows a `300×52pt` confirmation toast (`Added to Inbox`, `2.0s`). Holding a drag `>= 500ms` reveals Folder Hold Pills (`Inbox`, top 5 pinned/recent folders + horizontal scroll, `+` New Folder); dropping on `+` files the item and prompts inline for the folder name (Free users see `Inbox` + `Unlock Folders (Pro)`) (`declared` -> `interactive`).
- **Batch drops & folder ingestion:** Dropping multiple items or a Finder folder recursively imports supported audio files (skipping hidden/system files) and shows a single summary toast (`"Added 6 tracks · Skipped 1 unsupported file"`) (`declared` -> `failure-tested`).
- **Playlist / Album / Set expansion:** Dropping a playlist/album/set URL (including `watch?v=...&list=`, offering `"This Track"` vs `"Playlist"`) displays a non-blocking inline prompt: `"Playlist detected (N tracks) — [Import All to New Folder] [Top 25] [Cancel]"` (subject to the 35-track Free cap / `Inbox` fallback). Infinite YouTube Mixes (`list=RD...`) cap at top 25 or active track. Unavailable/private items are skipped without failing the batch, and duplicate folder names disambiguate (`Name (2)`) (`declared` -> `failure-tested`).
- **Canonical URL & duplicate handling:** Normalizes equivalent URLs (`youtu.be/<id>` == `youtube.com/watch?v=<id>`, stripped tracking params; `spotify:track:<id>` == `open.spotify.com/track/<id>`) and resolved local paths before duplicate check. Single duplicate drops surface `"Already in <Folder> — [Jump to Track] [Add Anyway]"`; batch drops auto-skip duplicates with a summary count (`declared` -> `interactive`).
- **Unsupported drop feedback:** Dropping unsupported files (`.pdf`, `.zip`, `.m4p` DRM) or unrecognized URLs shows a quiet inline toast without adding a broken item (`declared` -> `failure-tested`).
- **Local file persistence & recovery:** Local files store persistent security-scoped bookmarks (`URL.bookmarkData`) plus metadata fallback. Same-volume moves auto-resolve; missing/trashed files show `"File moved · Local"` with `[Locate…]` (`NSOpenPanel`) preserving folder, tags, favorite status, and queue position. Offline external drives or evicted iCloud files label `"Volume offline / iCloud download required"`; TCC folder denial offers `[Grant Access…]` (`declared` -> `failure-tested`).

### 4. Multi-Source Playback, YouTube Mini-Video & Dual-Mode Now Playing
**Job story:**
When I play a stashed track—or play audio from another app while my stash is idle—
I want reliable audio playback, media key control, and an optional mini-video view for YouTube,
so the notch is my single playback hub.

**Acceptance criteria:**
- **Metadata resolution:** Asynchronously resolves title, artist/channel, duration, and artwork on drop (via ID3/`AVAsset` for local files, oEmbed/API for URLs), falling back to monochrome source glyph placeholder if artwork is missing (`declared` -> `connected`).
- **Source-specific playback adapters & fallbacks:**
  - *Local files:* Native `AVPlayer`/`AVAudioEngine` (`declared` -> `device`).
  - *YouTube & SoundCloud:* Audio-first hidden `WKWebView` official embed bridge (`declared` -> `connected`). Embed-disabled (Error 150/101), age/geo-restricted, or SoundCloud Go+ preview-only tracks surface `"Embed restricted — [Open in Browser] [Skip]"` and auto-advance after `3s` in a queue (`declared` -> `failure-tested`).
  - *Spotify:* Fetches metadata via oEmbed; plays full tracks via Spotify Desktop App bridge (`spotify:` URI / AppleScript) when installed, falling back to labeled `30s Preview` embed + `[Open in Spotify]` when unavailable (`declared` -> `failure-tested`).
- **YouTube mini-video popover:** Only YouTube tracks show `play.rectangle` on the `64×64pt` artwork. Toggling it expands the `410pt` HUD downward to a `16:9` (`410×231pt`) video frame; closing or collapsing returns to audio-only without interrupting playback (`declared` -> `interactive`).
- **Dual-mode Now Playing & preemption:** Primary mode is the user's stashed queue. External Now Playing mirroring activates *only* when stash state is `stopped/idle` (pausing a stashed track does not auto-hijack the HUD) and ignores events from the app's own `WKWebView` or active Spotify-stash handoff (`declared` -> `failure-tested`). Starting a stashed track yields/pauses active mirrored external playback where supported (`declared` -> `device`).
- **macOS media keys & end-of-track advance:** Publishes active stashed track to `MPNowPlayingInfoCenter`, responds to `MPRemoteCommandCenter` media keys, and auto-advances through the active queue/folder (respecting Loop/Shuffle) (`declared` -> `device`).
- **Audio output device switcher:** Lists active CoreAudio output devices (`MacBook Speakers`, AirPods, external DACs) and sets the **macOS system default output device** (`AudioObjectSetPropertyData`) so local, `WKWebView`, and Spotify audio route consistently (`declared` -> `device`).
- **Playback speed & sleep timer (Pro):** Adjusts `0.5x`–`2.0x` on Local and YouTube; disables cleanly with `"1.0x (Unavailable for Spotify/SoundCloud)"` on adapters without speed APIs. Sleep timer supports `15m / 30m / 60m` and `"Stop after current track"` (`declared` -> `interactive`).

### 5. Full Library: Spotlight (`⌘K`), Folders, Tags, Favorites & Backup
**Job story:**
When my stashed collection grows,
I want folders, tags, favorites, instant search, queue management, and library backup,
so my curated music stash stays organized and portable.

**Acceptance criteria:**
- **Spotlight instant search & keyboard nav:** Opening Spotlight (`⌘K` or Library button) focuses the search input; typing filters by title, artist/channel, folder, `#tag`, and source type in `< 50ms` across 500+ tracks. Supports `↑/↓`, `↵` Play, `⌘↵` Play Next, `⌘T` Tag, `⌘M` Move, and `⌫` Remove (`declared` -> `device`).
- **Folders (Pro beyond Inbox) & non-destructive delete:** Create, rename, reorder, and delete folders; deleting a folder prompts `"Move N tracks to Inbox and delete folder?"` (`declared` -> `interactive`).
- **Tags (Pro) & Favorites:** Add/remove normalized tags (trimmed, lowercase, stripped `#`, max 32 chars) and filter by one or more tags. Users can favorite/star tracks (`like-button`) and filter by Favorites (`declared` -> `interactive`).
- **Up Next Queue:** Spotlight includes an `Up Next` queue view/tab supporting `"Play Next"`, `"Play Folder/Filter"`, and drag-reordering (`to-do-reorder`) (`declared` -> `interactive`).
- **Local persistence & Backup (Pro):** Persists locally via SwiftData and supports JSON full backup (tracks, folders, tags) + M3U playlist export/import (`declared` -> `failure-tested`).

### 6. Accessibility & Reduced Motion
- **Reduce Motion (`accessibilityDisplayShouldReduceMotion`):** Degrades all elastic springs, smoky delete dissolves (`320ms`), like particle bursts, and `260ms` per-character pop-ins to `150ms` `easeOut` opacity crossfades (`declared` -> `device`).
- **Reduce Transparency (`accessibilityDisplayShouldReduceTransparency`):** Replaces `NSVisualEffectView` translucency with opaque `#050507` / `#0C0C10` surfaces preserving contrast (`declared` -> `device`).
- **VoiceOver & Keyboard Parity:** All `30×30pt` icon halos expose `accessibilityLabel`s; scrub bar supports `accessibilityAdjustableAction` + `←/→` (`±5s`); all drag-drop actions have `⌘⇧V` and `Import Local Files…` equivalents (`declared` -> `device`).

### 7. Direct-Download Lifecycle, Freemium Licensing & Telemetry
- **Freemium boundary:**
  - **Free tier:** Up to `35` non-duplicate stashed tracks in `Inbox`/Queue, collapsed notch OR non-notched/external display pill (`180×30pt`), full drag-and-drop & local/streaming playback, `4-bar` equalizer, Spotlight search, and dual-mode Now Playing (`declared` -> `failure-tested`).
  - **Pro tier (`$12–$19` one-time lifetime):** Unlimited tracks, custom folders & tags, detachable floating mini-player (`260×68pt`), synced lyrics, playback speed/sleep timer, and JSON/M3U backup (`declared` -> `failure-tested`).
- **Cap enforcement & non-destructive downgrade:** At `35/35`, dropping track #36 shows a non-blocking toast (`"Free limit reached (35/35) — Remove a track or Unlock Pro"`) without losing clipboard URLs. Pro activates via signed license key with offline entitlement caching (`30`-day soft check); deactivated/refunded licenses keep all existing tracks, folders, tags, and JSON/M3U export readable and playable (`declared` -> `failure-tested`).
- **Menu bar, macOS 14.2+ & Sparkle 2:** Targets **macOS 14.2+** (`LSUIElement` configurable Dock icon, `SMAppService` Launch at Login), Developer ID signed & notarized, and Sparkle 2 EdDSA-signed `appcast.xml` (`minimumSystemVersion 14.2`) with manual `"Check for Updates…"` and never force-restarting during active playback (`declared` -> `production`).
- **Opt-in privacy-first telemetry:** First-run onboarding offers an off-by-default anonymous analytics toggle (source type + anonymized error codes only — zero track titles, URLs, or PII), controllable in Preferences (`declared` -> `interactive`).

---

## Interface States Described (Not Designed)

- **Empty:** Custom miniature notch-drop illustration (`empty-notch-drop.svg`), `"Drop tracks onto the notch"`, `"YouTube, Spotify, SoundCloud links, or audio files · ⌘⇧V"`, `[Import Local Files…]`.
- **Loading / Pending:** Pending row shows filename/domain + `matrix-dot-loader` / `skeleton-loader` until metadata resolves; playlists show track-count discovery progress.
- **Typical:** Collapsed notch (`32pt`) or pill (`180×30pt`) shows `18×18pt` art + `4-bar` equalizer; expanded `410pt` HUD shows player controls, auxiliary halos, and `4→7pt` Precision Pill Scrub. Spotlight (`⌘K`) shows search, underline tabs, and clean 2-line rows.
- **Dense:** 500+ tracks render as virtualized `44pt` 2-line rows in Spotlight with 1-line tail-truncated titles, `< 50ms` search filtering, and 60fps scroll (zero inline tag pills in rows).
- **Success:** Quick drop shows `300×52pt` `"Added to Inbox"` toast (`2.0s`).
- **Error / Retry:** Network/stream failure shows inline `"Retry"` / `"Open in Browser"` / `"Skip"` actions; missing local file shows quiet `"File moved · Local"` + `[Locate…]`.
- **Offline:** Local files play normally; streaming rows dim to `48%` opacity with `wifi.slash` indicator.
- **Gated / Permission-Denied:** At `35/35`, Spotlight footer shows `"35 / 35 Free tracks used · Unlock Unlimited Pro →"`; TCC folder denial offers `[Grant Access…]`.
- **Partial / Degraded:** Mixed batch drops ingest valid audio and summarize skipped items; Spotify without Desktop app shows `"30s Preview"`.
- **Deleting + Undo:** Removing a track (`⌫`) runs smoky dissolve (`320ms`) with a `3s` `⌘Z` Undo toast; deleting a folder confirms moving tracks to `Inbox`.
- **Update Available (Sparkle):** Update prompt elevates cleanly above active windows even in `LSUIElement` mode.

---

## Non-Goals (v1)

- **Non-music notch utilities:** No calendar, weather/stocks, Pomodoro timer, quick notes, or generic file-transfer shelf.
- **macOS 13 Ventura and earlier / Mac App Store (MAS):** Excluded; targets macOS 14.2+ direct download only.
- **Audio downloading / offline ripping of streaming services:** Excluded to avoid DMCA/ToS and commercial distribution risk.
- **Mandatory System Audio Recording / CoreAudio Process Tap:** Excluded from v1 defaults to avoid intimidating OS audio-capture permission prompts on launch.
- **Cloud sync / user accounts / Windows / iOS / full Spotify-YouTube account sync:** Excluded in v1; local-first with JSON/M3U export.

---

## Success Metrics

*(All target thresholds are `inferred` — founder targets, 2026-11-29.)*

| Metric | Definition | Target & Window | Instrument | Owner |
|---|---|---|---|---|
| **Drop-to-Play Success Rate** | % of dropped items that resolve metadata and start playback without error, split by source | `>= 95%` Local, `>= 85%` YT/SC, `>= 80%` Spotify w/ desktop app (first 30 days post-beta) | Opt-in anonymous source + error-code telemetry | Founder |
| **Activation (First Stash)** | % of new opt-in installs that drop `>= 3` items and play `>= 1` track within 24h | `>= 60%` (first 30 days post-launch) | Opt-in onboarding funnel event | Founder |
| **Free-to-Pro Conversion** | `(Checkout cohort / unique update-check installs)` or `(Pro opt-in / activated opt-in)` | `>= 5%` within 30 days of beta launch | Matched cohort (license checkouts vs Sparkle install pings) | Founder |
| **D7 Retention** | % of activated opt-in users playing/opening notch `>= 3` days in week 1 | `>= 35%` (first 30 days post-launch) | Opt-in daily active ping (no PII) | Founder |
| **Search & Frame Performance** | Spotlight filter latency (500 tracks) & HUD morph frame rate | `< 50ms` search, `60/120fps` morph, `< 2%` idle CPU (pre-v1.0 gate) | XCTest / Xcode Instruments | Founder |
| **Idle Memory Footprint** | Resident memory when collapsed and paused | `<= 120 MB` (local/idle), `<= 250 MB` (active `WKWebView`) (pre-beta & v1.0 gate) | Xcode Instruments | Founder |
| **Crash-Free Sessions** | % of sessions exiting cleanly without crash | `>= 99.5%` (first 30 days post-launch) | Opt-in crash reports | Founder |

---

## Open Questions

| Question | Current Thinking | Claim Status | Owner | Gate / Due | What Resolves It |
|---|---|---|---|---|---|
| Does `WKWebView` reliably play YouTube & SoundCloud audio in a collapsed `NSPanel` without macOS throttling or ad/login walls? | Likely yes if panel stays ordered-out/offscreen-rendered rather than hidden | `unverified` | Founder | Pre-build spike (Week 1) | 1-week technical spike on macOS 14.2+ / 15+ |
| How will external System Now Playing mirroring work on macOS 15.4+ where private `MRMediaRemote` APIs require Apple entitlements? | Use Apple Music / Spotify ScriptingBridge/AppleScript bridges; evaluate browser limits | `inferred` | Founder | Pre-build spike (Week 1) | Test on macOS 15.4+ / 26+; scope v1 mirroring if blocked |
| Should Spotify v1 strictly require Spotify Desktop app, or also support Web Playback SDK (Premium OAuth)? | Start with Spotify Desktop bridge + oEmbed `30s` fallback; Web Playback SDK in v1.1 | `inferred` | Founder | Pre-beta | Spike + feedback from first 20 beta testers |
| Product name, domain, bundle ID, MoR/licensing provider (Lemon Squeezy vs Paddle), and exact Pro price (`$12/$15/$19`)? | TBD | `unverified` | Founder | Pre-alpha / before notarization | Founder business & naming lock |
| Audio visualizer architecture (`AVAudioEngine` FFT + simulated streaming vs CoreAudio Process Tap)? | **Resolved:** Hybrid (`AVAudioEngine` FFT + reactive streaming, zero OS prompts) | `verified` (spec) | Founder | Locked (`build-spec.md`) | — |

---

## Plugin Workspace Navigation, Touch Bar Control Strip & Overflow Pagination (v2.3.1+)

*(Locked product requirement — approved 2026-12-01.)*

1. **Split Top Navigator & Physical Camera Safe Zones:**
   - **Left wing:** `⊞ Overview` toggle button (shows `⊞ Overview` when active, shrinks to `⊞` icon-only when a dedicated plugin view is active).
   - **Center camera dead zone:** In wide Overview (`744pt`) on hardware-notch Macs, reserve a hard `186pt` center dead zone so navigator controls never collide with the physical MacBook Pro camera cutout. In narrow dedicated views (`460pt`), reserve `max(34, hardwareNotchHeight + 2)` top clearance so the navigator sits cleanly below the camera.
   - **Right wing:** Shrink-wrapped, right-aligned plugin pill container flush against the `+` Plugin Store button. Inactive plugins render as **compact icons only** (with native hover tooltips); the **active** plugin smoothly expands to show **Icon + Title**.
2. **MacBook Touch Bar Control Strip Overflow (`> 5` installed plugins):**
   - When total navigator tabs exceed `5`, the right-aligned pill container caps its compact view at `4` icons plus a **left chevron button (`‹`)** on its left edge (`[ ‹  icon1  icon2  icon3  icon4 ] (+)`) — preserving the `186pt` camera safe zone.
   - Clicking `‹` expands the **current navigator row itself** leftward (tucking `⊞ Overview` aside and automatically applying `34pt` camera clearance on hardware-notch Macs), shrink-wrapping flush right when all plugins fit and expanding to full width with 1:1 click-and-drag + edge fade masks only when plugins overflow the row.
   - Users can **drag horizontally** across the overflowing Touch Bar strip to browse the full plugin list, select any plugin (which auto-collapses the strip), or click **`›`** on the left edge to collapse back to the compact control strip.
3. **Overview 4-Column Card Pagination (`> 4` total cards):**
   - Every Overview column is hard-clamped to uniform `172pt` height with clean clipping and vertical scroll fallback for tall plugin lists (e.g., 6+ live AI Agent sessions).
   - When total Overview cards exceed `4`, cards paginate into pages of `4` with **horizontal drag/swipe gesture navigation** (with elastic edge resistance and refined magnetic spring snap) plus a compact **`‹  • ◦  ›` pagination bar** (auto-hidden when `<= 4` cards).
4. **Unified Morph Motion (Refined Magnetic):**
   - Expanding, collapsing, and switching between Notch and Floating Pill must animate a single continuous silhouette (`NotchMorphShape`, `response: 0.38, dampingFraction: 0.84` expand/morph; `response: 0.34, dampingFraction: 0.88` collapse), automatically degrading to `.easeOut` when macOS Reduce Motion is enabled.
