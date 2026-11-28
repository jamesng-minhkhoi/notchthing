# User Journeys: Notch Music Player

End-to-end flows connecting triggers, surfaces, motion transitions, edge branches, and verification gates.

---

## Journey 1: First-Run Onboarding & Empty Stash
1. **Launch:** App starts as `LSUIElement` menu bar + notch utility (`macOS 14.2+`). Detects active screen (`auxiliaryTopLeftArea`/`auxiliaryTopRightArea` on notched MacBook -> `32pt` collapsed wings; non-notched / external display -> `180×30pt` top-center pill).
2. **Privacy-First Telemetry Prompt:** Optional, off-by-default anonymous analytics toggle (source type + error codes only, zero PII).
3. **Empty Stash (`⌘K` or Library click):** Centered Spotlight (`560×440pt`) opens (`motion.overlay`) showing `empty-notch-drop.svg`, `texts-reveal` headline/sub, and `Import Local Files…` pill button.

---

## Journey 2: Drag-and-Drop & `⌘⇧V` Capture
1. **Trigger:** User drags a YouTube/Spotify/SoundCloud URL, playlist URL, audio file, or Finder folder over the notch (or presses `⌘⇧V` from anywhere).
2. **Drag-Over (`0ms`):** Notch expands immediately (`motion.expand`).
3. **Branch A — Quick Drop (`< 500ms` release):**
   - Files immediately to `Inbox`.
   - Shows `300×52pt` toast (`matrix-dot-loader` / `thinking-states` `"Fetching metadata…"` -> `text-states-swap` `"Added to Inbox"`, `2.0s` auto-dismiss).
4. **Branch B — Hold (`>= 500ms`):**
   - Reveals Folder Hold Pills (`Inbox`, top 5 folders + horizontal scroll, `+` New Folder) with `avatar-group-hover` lift.
   - Dropping on `+` files the track and prompts inline for folder name (Free users see `Inbox` + `Unlock Folders (Pro)`).
5. **Branch C — Playlist / Album / Set URL (or `watch?v=...&list=`):**
   - Prompts `"This Track"` vs `"Playlist (N tracks)"` -> `[Import All to New Folder] [Top 25] [Cancel]` (infinite `RD...` mixes cap at 25; private/unavailable tracks skipped).
6. **Branch D — Edge Cases:**
   - *Batch / Folder:* Recursively imports supported audio, skips hidden/system files, shows 1 summary toast (`"Added 6 tracks · Skipped 1 unsupported"`).
   - *Duplicate (canonical URL / resolved path):* Single drop -> `"Already in <Folder> — [Jump to Track] [Add Anyway]"`; batch -> auto-skip.
   - *Free 35/35 Cap:* Non-blocking toast (`"Free limit reached (35/35) — Remove a track or Unlock Pro"`), URL stays in clipboard.
   - *Unsupported / `.m4p` DRM:* Quiet error toast without adding broken row.

---

## Journey 3: Daily Playback, Gestures & In-Place Sub-Views
1. **Expand (`200ms` hover intent or click):** Collapsed notch (`32pt`) fluidly morphs (`matchedGeometryEffect` + `motion.expand`) into the `410pt` Magnetite HUD.
2. **Primary Controls:**
   - Transport (`Prev`, `Play/Pause` with `icon-swap`, `Next`) + Jiggicons hover/tap (`motion.snap`) + `like-button` Favorite burst.
   - Precision Pill Scrub (`4→7pt` hover + `10pt` thumb, `16pt` hit area, `SF Mono` timestamps).
   - Trackpad two-finger horizontal swipe (`deltaX > 24pt`) skips Next/Prev.
3. **In-Place Sub-Views (`motion.subviewSlide` `14pt` horizontal slide + `card-resize`):**
   - **YouTube Video (`play.rectangle`):** Expands `410pt` HUD to `16:9` (`410×231pt`); collapsing returns to audio-only seamlessly.
   - **Synced Lyrics (`quote.bubble`, Pro):** Scrolls LRC lines (`texts-reveal`) with `#EDEDEF` active line.
   - **Output / Speed / Timer (`headphones` -> `dropdown-menu-morph`):** Switches macOS system default CoreAudio output device (`AudioObjectSetPropertyData`); adjusts `0.5x–2.0x` speed (Local/YouTube; disabled on Spotify/SoundCloud); sets Sleep Timer (`15m/30m/60m/End of track`).
4. **Detachable Mini-Player (`pip.enter`, Pro):** Detaches to always-on-top `260×68pt` window; clamps on display unplug; `pip.exit` snaps back to notch.

---

## Journey 4: Library Organization (`⌘K` Spotlight)
1. **Open (`⌘K` or `list.bullet`):** Centered `560×440pt` Spotlight (`motion.overlay`) focuses search input (`number-pop-in` `260ms` typing, `< 50ms` filter across 500+ tracks, `input-clear-with-dissolve` on `×`).
2. **Browse & Act:** `tabs-sliding` underline tabs (`All`, `Inbox`, folders, `Favorites`, `#tag`), Clean 2-line rows (`44pt`), `↑/↓` + `↵` Play, `⌘↵` Play Next, `⌘T` Tag, `⌘M` Move, `⌫` Remove (`delete-with-smoky-dissolve` + `3s` `⌘Z` Undo toast).
3. **Up Next Queue:** Drag-reorder tracks (`to-do-reorder`).
4. **Recovery & Backup:** Missing local file -> `"File moved · Local"` + `[Locate…]` (`NSOpenPanel` preserving folder/tags/queue); Offline -> `48%` opacity + `wifi.slash`; Pro JSON/M3U export/import in Settings.

---

## Journey 5: Dual-Mode System Now Playing & Multi-Display
1. **Idle Mirror:** When stash is `stopped/idle`, notch mirrors external app Now Playing (ignoring self-originating `WKWebView` / Spotify-stash handoff).
2. **Preemption:** Playing any stashed track yields/pauses external playback and takes over the HUD & `MPNowPlayingInfoCenter`.
3. **Multi-Display:** Window follows active focus (or cursor screen during active drags).

---

## Journey 6: Pro Upgrade, Offline Grace & Sparkle Updates
1. **Upgrade:** Enter signed Pro key -> `30`-day soft offline entitlement cache -> unlocks unlimited tracks, folders, tags, mini-player, lyrics, speed/timer, backups.
2. **Downgrade / Refund:** Non-destructive — existing tracks/folders/tags remain readable & exportable.
3. **Updates:** Sparkle 2 EdDSA-signed `appcast.xml` (`minimumSystemVersion 14.2`); never interrupts active playback.
