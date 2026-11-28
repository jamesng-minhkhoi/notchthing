# Wireframes & Pattern Annotations: Notch Music Player

Every surface from [ui-ontology.md](ui-ontology.md) with exact `comp.*`, `motion.*`, and `transitions.dev` (`t.*`) annotations so any parallel AI session knows **what UI goes where** and **which motion/state pattern applies**.

---

## 1. Collapsed Anchors (`surface.notchCollapsed` XOR `surface.pillCollapsed`)

### 1A. `surface.notchCollapsed` (`32pt` tall, flush with hardware notch)
```
+-------------------------------------------------------+
| [comp.artwork 18x18] | Hardware Notch | [comp.equalizer] |
|  radius.xs (4pt)     |                |  4-bar #EDEDEF   |
+-------------------------------------------------------+
```
- **Idle / Empty:** Hidden or `2px` hairline bezel indicator (user setting).
- **System Mirror (`mirrorDimmed`):** Same layout at `70%` opacity when stash is `stopped`.
- **Loading Drop:** `comp.equalizer` swaps (`icon-swap`) to `comp.loaderStatus` (`matrix-dot-loader`).
- **Triggers:** `200ms` hover intent or click -> `motion.expand` (`matchedGeometryEffect`); `0ms` drag-over -> `motion.expand`.

### 1B. `surface.pillCollapsed` (`180×30pt` floating pill, Free on non-notch/external)
```
  +-----------------------------------------------+
  | [comp.artwork 18x18]  Track Title...  [eq4]   |
  +-----------------------------------------------+
```

---

## 2. `surface.hudExpanded` (`410pt` wide, `radius.hud` `24pt` bottom)

### 2A. Primary `PlayerStage` (`~148pt` tall)
```
+-----------------------------------------------------------------------+
|  (pad 16pt top, 20pt H, 18pt bottom; 12% tint.artworkAmbient glow)    |
|                                                                       |
|  +--------------+   Luv(sic) pt3 (feat. Shing02)   [comp.equalizer]   |
|  | comp.artwork |   Nujabes · YouTube                                 |
|  |   64x64pt    |                                                     |
|  |  [play.rect]*|                                                     |
|  +--------------+                                                     |
|                                                                       |
|  2:14  [========o============================]  5:22   (comp.scrubBar) |
|                                                                       |
|  (<<)   (||)   (>>)         [♥]  [Vid]*  [Lyr]  [Out]  [Lib (badge)]  |
|  <-- comp.iconHalo 30pt (Jiggicons + icon-swap + like-button) ----->  |
+-----------------------------------------------------------------------+
```
- `*` `[Vid]` (`play.rectangle`) renders **only** when `track.source == .youtube`.
- `[Lib]` carries `comp.notificationBadge` (`notification-badge`) for newly stashed Inbox/Queue count.
- **Collapse:** Pointer exit -> `280ms` grace -> `motion.collapse`.

### 2B. `surface.hudLyrics` (`410×148pt`, swaps in-place via `motion.subviewSlide`)
```
+-----------------------------------------------------------------------+
|  Lyrics · Luv(sic) pt3                       [comp.buttonSoft: Done]  |
|                                                                       |
|  Once together, now where do we go?            (type.lyricsInactive)  |
|  All I can say is I'm wishing you well         (type.lyricsActive)    |
|  When the beat drops back into the room...     (texts-reveal)         |
+-----------------------------------------------------------------------+
```

### 2C. `surface.hudVideo` (`410×231pt`, `card-resize` + `motion.subviewSlide`)
```
+-----------------------------------------------------------------------+
|  +-----------------------------------------------------------------+  |
|  |  16:9 YouTube WKWebView (comp.videoFrame)      [Hide Video]     |  |
|  +-----------------------------------------------------------------+  |
|  2:14  [========o============================]  5:22   (comp.scrubBar) |
+-----------------------------------------------------------------------+
```

### 2D. `surface.hudOutputTools` (`260pt` popover from `[Out]`, `dropdown-menu-morph`)
```
+-----------------------------------------+
|  Output Device        (comp.menuPopover)|
|  > AirPods Pro                      ✓   |
|    MacBook Pro Speakers                 |
|-----------------------------------------|
|  Speed: [0.5x] [1.0x*] [1.25x] [1.5x]   |
|  Timer: [15m]  [30m]   [End of Track]   |
+-----------------------------------------+
```
- Speed pills disable cleanly (`"Unavailable for Spotify/SoundCloud"`) when source lacks speed API.

---

## 3. Drag-and-Drop Overlays (`NSPanel`, `card-resize`)

### 3A. `surface.dropToast` (`300×52pt`, `motion.toast` + `text-states-swap`)
```
+--------------------------------------------------+
|  (✓)  Added to Inbox        (comp.toastBanner)   |
|       Fred again.. — Boiler Room                 |
+--------------------------------------------------+
```
- Variants: `Pending` (`thinking-states` + `shimmer-text`), `Batch Summary` (`"Added 6 · Skipped 1"`), `Cap` (`"Free limit 35/35"`), `⌘Z Undo` (`3s`), `Error` (`"Unsupported item"`).

### 3B. `surface.folderHold` (`340pt`, drag hold `>= 500ms`, `avatar-group-hover`)
```
+--------------------------------------------------------+
|  Drop into folder…                                     |
|  [ Inbox ]  [ Chill ]  [ Work ]  [ DJ Prep ]   [ + ]   |  <- comp.pillFolderTag
+--------------------------------------------------------+
```

### 3C. `surface.playlistPrompt` (`360pt`) & `surface.duplicatePrompt` (`340pt`)
```
+----------------------------------------------------------+
|  Playlist detected (42 tracks)                           |
|  [Import All to New Folder]  [Top 25]  [This Track] [×]  |  <- 1x buttonPrimary + buttonSoft
+----------------------------------------------------------+
```
```
+----------------------------------------------------------+
|  Already in Chill                                        |
|  [Jump to Track]   [Add Anyway]                          |
+----------------------------------------------------------+
```

---

## 4. `surface.spotlight` (`⌘K`, `560×440pt` max, `motion.overlay`)

```
+-----------------------------------------------------------------------+
|  (Q)  Search tracks, folders, or #tags...           (×)        [⌘K]   |  <- comp.textInput
|       [number-pop-in 260ms typing · input-clear-with-dissolve on ×]   |
+-----------------------------------------------------------------------+
|  All    Inbox    Chill    Work    Up Next    Favorites   |  #tag ▾    |  <- comp.underlineTabs (tabs-sliding)
+-----------------------------------------------------------------------+
|  > [30x30]  Luv(sic) pt3 (feat. Shing02)             [♥]    Playing   |  <- comp.trackRow (selected)
|             Nujabes · YouTube · Chill                                 |
|    [30x30]  Boiler Room London                              1:10:04   |  <- comp.trackRow
|             Fred again.. · SoundCloud · DJ Prep                       |
|    [30x30]  demo_mix_v4_master.wav                       [Locate…]    |  <- missingFile (quiet)
|             File moved · Local                                        |
|    [30x30]  Let It Happen (48% opacity)                   [wifi.slash]|  <- offline
+-----------------------------------------------------------------------+
|  ↵ Play · ⌘↵ Next · ⌘T Tag · ⌘M Move · ⌫ Del   35/35 [Unlock Pro →]   |  <- get-pro-button
+-----------------------------------------------------------------------+
```
- **Empty State:** `comp.emptyState` (`empty-notch-drop.svg` + `texts-reveal` + `[Import Local Files…]`).
- **Missing File / TCC Denial:** `missingFile` shows `"File moved · Local"` + `[Locate…]`; `tccDenied` shows `"Folder access needed"` + `[Grant Access…]`.
- **Up Next Tab:** Uses `comp.queueRow` (`to-do-reorder` drag-reorder).
- **Delete (`⌫`):** Runs `delete-with-smoky-dissolve` (`320ms`) + `surface.dropToast` (`⌘Z` Undo `3s`).
- **Delete Folder:** `comp.confirmationDialog` (`"Move N tracks to Inbox and delete folder?"`).

---

## 5. `surface.miniPlayer` (`260×68pt`, Pro, `motion.overlay`)
```
+--------------------------------------------+
| [44x44]  Luv(sic) pt3             [||] >>| |
| [Art  ]  Nujabes · 2:14 / 5:22        [⧉]  |  <- pip.exit docks back to notch
+--------------------------------------------+
```

---

## 6. `surface.menuBarItem`, `surface.onboarding`, `surface.settings`, `surface.sparkleUpdate`
- **`surface.menuBarItem`:** `menubar-icon.svg` (`18×18pt`) drop target -> `Inbox`; click opens `NSMenu` (`Open Library ⌘K`, `Paste URL ⌘⇧V`, `Check for Updates…`, `Settings… ⌘,`, `Quit`).
- **`surface.onboarding` (`380pt`, First Launch):** App icon + welcome + `comp.toggle` (`"Share anonymous error & source telemetry (no track names or URLs)"`, off by default) + `comp.buttonPrimary` (`Get Started`).
- **`surface.settings` (`520×400pt`, macOS `Settings`):** Tabs: `General` (Launch at Login `comp.toggle`, Show over Fullscreen, Dock Icon, Mirror System Now Playing, Active Display Picker), `Shortcuts` (`Toggle Notch`, `⌘⇧V`, `⌘K`, `Two-finger swipe`), `Backup` (Export/Import JSON & M3U), `Pro License` (Key `comp.textInput` + `Activate` / `Deactivate`).
- **`surface.sparkleUpdate`:** Sparkle 2 EdDSA prompt; defers `"Install & Relaunch"` while playback is active.
