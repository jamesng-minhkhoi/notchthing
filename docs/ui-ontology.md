# UI & Design System Ontology (AI Implementation Contract)

Complete, deterministic mapping from **Screen/Surface** -> **Layout & Dimensions** -> **Component IDs** -> **Design Tokens** (`design-system.md`) -> **Motion & `transitions.dev` IDs** (`motion-system.md`) -> **States & Verification Gates**.

---

## 1. Surface & Window Ontology (All Nodes)

| Surface ID | AppKit / SwiftUI Container | Dimensions & Radii | Background & Rim Tokens | Trigger & Motion |
|---|---|---|---|---|
| `surface.notchCollapsed` | `NSPanel` (`.nonactivatingPanel`, `.borderless`, `.fullScreenAuxiliary`) | `32pt` tall, flush with notch (`auxiliaryTopLeftArea`/`RightArea`); `radius.notch` (`12pt` bottom) | `surface.notch` (`#000000`) | Idle / Playing / Mirror; `motion.collapse` |
| `surface.pillCollapsed` | `NSPanel` (non-notch / external display) | `180×30pt`, `radius.pill` (`999pt`) | `surface.pill`, `border.rim` (`0.5px`) | Non-notched screen; `motion.collapse` |
| `surface.hudExpanded` | Same `NSPanel` morphed via `matchedGeometryEffect` | `410pt` wide (`~148pt` tall); `radius.hud` (`24pt` bottom) | `surface.hud` + `tint.artworkAmbient` (`12%`) + `border.rim` | `200ms` hover / `0ms` drag / click; `motion.expand` |
| `surface.hudVideo` | In-place expansion of `surface.hudExpanded` | `410×231pt` (`16:9` video frame); `radius.hud` (`24pt` bottom) | `surface.hud`, `border.rim` | `play.rectangle` on YouTube track; `card-resize` + `motion.subviewSlide` |
| `surface.hudLyrics` (**not shipped**: no lyrics source, so no button opens it) | In-place swap inside `surface.hudExpanded` | `410×148pt`; `radius.hud` (`24pt` bottom) | `surface.hud`, `border.rim` | `quote.bubble`; `motion.subviewSlide` (`14pt` X) |
| `surface.hudOutputTools` | Anchored popover from `headphones` halo | `260pt` wide, auto-height; `radius.overlay` (`16pt`) | `surface.spotlight`, `border.rim` | `headphones` click; `dropdown-menu-morph` |
| `surface.dropToast` | Notch-anchored `NSPanel` (Success / Batch / Error / Cap / `⌘Z` Undo) | `300×52pt`; `radius.hud` (`24pt` bottom) | `surface.hud`, `border.rim` | Quick drop `< 500ms` or delete; `motion.toast` + `text-states-swap` |
| `surface.folderHold` | Notch-anchored `NSPanel` | `340pt` wide; `radius.hud` (`24pt` bottom) | `surface.hud`, `border.rim` | Drag hold `>= 500ms`; `motion.snap` + `card-resize` |
| `surface.playlistPrompt` | Notch-anchored `NSPanel` | `360pt` wide; `radius.hud` (`24pt` bottom) | `surface.hud`, `border.rim` | Playlist/Album/Set URL drop; `card-resize` |
| `surface.duplicatePrompt` | Notch-anchored `NSPanel` | `340pt` wide; `radius.hud` (`24pt` bottom) | `surface.hud`, `border.rim` | Single duplicate URL/file drop; `motion.snap` |
| `surface.spotlight` | Centered floating `NSPanel` (keyboard-focusable) | `560pt` wide, max `440pt` tall; `radius.overlay` (`16pt`) | `surface.spotlight`, `border.rim` | `⌘K` or `list.bullet`; `motion.overlay` |
| `surface.miniPlayer` | Detached floating `NSPanel` (`.floating`, clamped on display change) | `260×68pt`; `radius.overlay` (`16pt`) | `surface.spotlight`, `border.rim` | `pip.enter`; `motion.overlay` |
| `surface.menuBarItem` | `NSStatusItem` (`menubar-icon.svg` template, drop target) | `18×18pt` icon + native `NSMenu`: identity header first (`MenuBarHeaderView`, `52pt`: chosen app icon `36pt`, **NotchThing**, status dot + the Settings sidebar's update line with the version, chevron), then the actions; titles carry no shortcut text (the key column shows it); `Quit NotchThing` sits alone after a separator | System menu bar template; header highlight `quaternaryLabelColor`, dot green / grey / `settings.accent` / red by update state | Always active; quick drop -> `Inbox`; header click -> Settings › Updates (`openSettings(category:)`) |
| `surface.onboarding` | `NSWindow` (titled, transparent title bar, `.floating`) — `OnboardingWindowController` | `780×620pt`; left column `404pt`; stage inset `12pt`, `radius.overlay` (`16pt`) | `settings.paper` + `SettingsWallpaper` stage, pure-black notch preview | First launch (`nt.onboardingV3Seen`) + `Welcome Guide…`; steps 1–2 swap with `motion.subviewSlide` + `silkContentTransition` |
| `surface.onboardingCoach` | SwiftUI card inside the HUD `VStack`, under `unifiedMorphHUD` (`NotchWindowState.coach`) | `340pt` wide, `radius.overlay` (`16pt`), arrow `12pt`; panel `330 -> 560pt` while active | `settings.paper`, `border.rim` (`0.5px` ink `.12`) | "Show me around" (steps 3–5); in `sequoiaSnappy` scale `.96` top, out `easeOut .18`; rides HUD expand/collapse in the same transaction |
| `surface.settings` | `NSWindow` (`.titled`, `.closable`, `.miniaturizable`, `.resizable`, `.fullSizeContentView`, hidden title; traffic lights sit over the sidebar; frame autosaved as `NotchThingSettings`, except a height of 90% of the screen or more, which reopens at the default size) hosting `SettingsAndLicenseView` | Onboarding split: default `1020×660pt`, min `940×600pt`. `184pt` sidebar (inline search `⌘F`, labelled sections Appearance, Plugins, Behavior, Displays, Advanced, Updates; identity footer: app logo `28pt` + `NotchThing x.y.z` + the Updates status line) \| controls column `400–560pt`, `44pt` top: two-tone heading (line 2 wraps to 2 lines) -> `16pt` -> grouped cards (rows min `48pt`, description on line 2, max 2 lines; selection cards never inside a card) \| stage fills the rest (`12pt` gutters, radius `16`): wallpaper stays, content per pane swaps (Appearance live preview + Collapsed/Expanded; Plugins pin notch + tray; Behavior/Displays/Advanced/Updates show what the setting produces; Advanced shows the config with the token masked) | `settings.paper` `#10120F` (Settings-only reversal of the OLED rule; notch preview stays `#000`), `settings.card`, single `settings.accent` | Menu bar -> Settings (`⌘,`; deminiaturizes if minimized); pane switch `motion.subviewSlide`: column blur-dissolve + heading `texts-reveal`, stage content `settingsStageSwap` (blur 4, scale .96). Bearer token shows masked (dots + last 4) until Reveal; Copy config copies the real config. **Plugins drag-to-pin:** tray chips `.draggable(pluginId)` (lift `1.02×`, accent ring), notch wings `.dropDestination` (in-flight accent `1pt` outline + "Drop to pin"; targeted `1.5pt` + `accentSoft`, `motion.snap`; landing `motion.expand`), tray drop unpins; heading line 2 rolls to "Drop to pin it on the left/right." from real targeting. **Non-drag path:** row placement menu (Pin left / Pin right / Not pinned / Collapsed mode: Automatic, Rotate, Pinned / Preferences…) + VoiceOver "Pin left/right" actions on chips |
| `surface.sparkleUpdate` | Sparkle 2 `SPUStandardUserDriver` window | System modal | Native macOS window | Background/manual check (never interrupts playback) |

---

## 2. Component -> Token -> Motion -> State Contract (All Nodes)

| Component ID | Structure & Typography Tokens | Spacing & Radii Tokens | Color Tokens | Motion & `transitions.dev` Mapping | Required States |
|---|---|---|---|---|---|
| `comp.artwork` | `18×18` (notch), `30×30` (row), `44×44` (mini), `64×64` (HUD) | `radius.xs` (`4pt`), `sm` (`6pt`), `md` (`9pt`), `art` (`13pt`) | `0.5px` inner highlight; fallback `#121216` + `music.note` `24%` | `matchedGeometryEffect` (`motion.expand`); `skeleton-loader-and-reveal` | `loading`, `loaded`, `missingFallback` |
| `comp.equalizer` | 4 vertical bars (`2.5pt` wide, `space.1` `4pt` gap) | `radius.pill` | `text.primary` (`#EDEDEF`) | `scaleY(0.38...1.0)` playing; `220ms` settle to `4pt` paused | `playing`, `paused`, `idle`, `mirrorDimmed` |
| `comp.scrubBar` | `type.timestamp` (`10.5pt` `SF Mono`) flanking bar; `16pt` hit area | `space.3` (`12pt`) gap; `4pt->7pt` bar, `10pt` thumb, `radius.pill` | Track `12%` white; fill `#EDEDEF`; thumb `#FFFFFF` | `motion.scrub` (`interactiveSpring`); `motion.snap` thumb | `idle`, `hover`, `scrubbing`, `disabled` |
| `comp.iconHalo` | `30×30pt` hit target, `15×15pt` SF Symbol (`18×18` Play/Pause) | `radius.pill` | `surface.halo` (`10%` hover, `16%` active); `#EDEDEF` / `#8E8E93` | Jiggicons (`motion.snap`); `icon-swap` (Play/Pause, Video, Pip); `like-button` (Favorite) | `default`, `hover`, `pressed`, `active`, `disabled` |
| `comp.notificationBadge` | Count badge (`10pt` `SF Mono`) on `list.bullet` halo | `radius.pill` | `#EDEDEF` fill, `#050608` text | `notification-badge` (`motion.snap` pop) | `hidden`, `visible`, `incrementing` |
| `comp.buttonPrimary` | `type.chip` (`11.5pt` Medium/Semibold) | `6pt×14pt` pad, `radius.pill` | `#EDEDEF` fill, `#050608` text | `motion.primitive` (`0.97×` press); `get-pro-button` sheen | `default`, `hover`, `pressed`, `focused`, `loading`, `disabled` |
| `comp.buttonSoft` | `type.chip` (`11.5pt` Medium) | `6pt×14pt` pad, `radius.pill` | `8%` white fill, `0.5px` `14%` rim, `#EDEDEF` text | `motion.primitive` (`0.97×` press) | `default`, `hover`, `pressed`, `focused`, `compact`, `disabled` |
| `comp.pillFolderTag` | `type.chip` (`11.5pt` Medium) | `5pt×11pt` pad, `space.2` (`8pt`) gap, `radius.pill` | `7%` fill; `selected` `#EDEDEF` / `#050608`; `dragTarget` `14%` + `55%` rim | `motion.primitive`; `avatar-group-hover` (Folder Hold stack) | `default`, `hover`, `selected`, `dragTarget`, `removable`, `proLocked` |
| `comp.textInput` | `type.spotlightInput` (`15pt` Regular) | `8pt×12pt` pad, `radius.md` (`9pt`) | `4%` fill, `0.5px` `12%` rim; `focused` `45%` rim + `2pt` halo | `number-pop-in` (`260ms` typing); `input-clear-with-dissolve` (`×`); `±4pt` error shake | `empty`, `focused`, `typing`, `clearing`, `error`, `disabled` |
| `comp.underlineTabs` | `type.tab` (`12pt` Medium / Semibold active) | `space.4` (`16pt`) gap; `1.5px` bottom bar | `#8E8E93` inactive; `#EDEDEF` active | `tabs-sliding` (`matchedGeometryEffect(id: "tabIndicator")`) | `inactive`, `hover`, `active` |
| `comp.trackRow` | `type.rowTitle` (`13pt`) + `type.rowSub` (`11.5pt`) + `type.timestamp` | `44pt` row height, `space.2` (`8pt`) pad, `radius.md` (`9pt`) | `surface.rowActive` (`8%`); `offline` `48%` opacity + `wifi.slash` | `delete-with-smoky-dissolve` (`⌘⌫`); `skeleton-loader-and-reveal` | `default`, `hover`, `selected`, `playing`, `missingFile`, `offline`, `tccDenied`, `embedRestricted` |
| `comp.queueRow` | `type.rowTitle` (`13pt`) + drag handle + `type.timestamp` | `44pt` row height, `space.2` (`8pt`) pad, `radius.md` (`9pt`) | `surface.rowActive` (`8%`) | `to-do-reorder` (`1.02×` lift + sibling spring) | `default`, `dragging`, `playing` |
| `comp.lyricsView` | `type.lyricsActive` (`13.5pt`) + `type.lyricsInactive` (`12.5pt`) | `space.2` (`8pt`) line gap | `#EDEDEF` active; `#8E8E93` inactive | `texts-reveal` + smooth auto-scroll | `synced`, `plainFallback`, `empty`, `loading` |
| `comp.videoFrame` | `16:9` `WKWebView` + `Hide Video` soft pill | `radius.md` (`9pt`) inner frame | `0.5px` `12%` rim | `card-resize` + `motion.subviewSlide` | `loading`, `playing`, `errorRestricted` |
| `comp.menuPopover` | `type.rowTitle` (`13pt`) CoreAudio devices + Speed/Timer row | `radius.overlay` (`16pt`), `space.2` (`8pt`) pad | `surface.spotlight`, `border.rim` | `dropdown-menu-morph` from `headphones` halo | `closed`, `open`, `deviceSelected`, `speedDisabled` |
| `comp.toastBanner` | `type.rowTitle` (`13pt`) + `type.rowSub` (`11.5pt`) + optional `Undo` pill | `space.3` (`12pt`) pad, `radius.hud` (`24pt`) | `surface.hud`, `border.rim`, `semantic.success` / `error` | `motion.toast` + `text-states-swap` | `pending`, `successInbox`, `batchSummary`, `capReached`, `undoDelete`, `error` |
| `comp.loaderStatus` | `type.rowSub` (`11.5pt`) | `4×4` dot matrix (`2.5pt` gap) | `#EDEDEF` / `#8E8E93` | `matrix-dot-loader`, `thinking-states`, `shimmer-text` | `loading`, `resolving`, `complete` |
| `comp.emptyState` | `empty-notch-drop.svg` + `13.5pt` title + `11.5pt` sub | `space.6` (`24pt`) vertical pad | `#EDEDEF` + `#8E8E93` | `texts-reveal` (40ms stagger) | `empty` |
| `comp.toggle` | `36×20pt` track, `16×16pt` knob | `2pt` inset, `radius.pill` | `off` `14%` track + `#EDEDEF` knob; `on` `#EDEDEF` + `#050608` | `motion.primitive` (`spring(0.24, 0.92)`, zero overshoot) | `off`, `on`, `disabled` |
| `comp.confirmationDialog` | `type.trackTitle` + `type.rowSub` + `[Confirm] [Cancel]` pills | `space.4` (`16pt`) pad, `radius.overlay` (`16pt`) | `surface.spotlight`, `border.rim` | `motion.overlay` | `open`, `confirmed`, `cancelled` |

---

## 3. Cross-Cutting Ontology Rules (Mandatory for Verification)

- **Accessibility (`Reduce Motion`):** When `accessibilityDisplayShouldReduceMotion == true`, all `motion.*` springs, `delete-with-smoky-dissolve`, `like-button` bursts, and `number-pop-in` (`260ms`) degrade to `150ms` `easeOut` opacity crossfades.
- **Accessibility (`Reduce Transparency`):** When `accessibilityDisplayShouldReduceTransparency == true`, `surface.hud`, `surface.spotlight`, and `surface.pill` swap `NSVisualEffectView` for opaque `#050507` / `#0C0C10`.
- **Keyboard & VoiceOver Parity:** Every `comp.iconHalo` has an `accessibilityLabel`; `comp.scrubBar` implements `accessibilityAdjustableAction` (`±5s`); all drag-drop surfaces have `⌘⇧V` and `Import Local Files…` paths.
- **Multi-Display & Freemium Invariants:** `surface.pillCollapsed` is **Free**; `surface.miniPlayer` (`260×68pt`) is **Pro** and clamps to visible screen bounds on monitor unplug.

---

## 4. Semantic Relationship Graph (What Connects to What)

- **Mutual Exclusion (`XOR`):**
  - `surface.notchCollapsed` `XOR` `surface.pillCollapsed` (per active screen: hardware notch vs. non-notched/external pill).
  - `surface.notchCollapsed` `XOR` `surface.hudExpanded` `XOR` `surface.dropToast` `XOR` `surface.folderHold` `XOR` `surface.playlistPrompt` `XOR` `surface.duplicatePrompt` (all share the single notch-anchored `NSPanel` via `matchedGeometryEffect` / `card-resize`).
  - `surface.hudExpanded` `containsExactlyOneOf`: `PlayerStage` `XOR` `surface.hudLyrics` `XOR` `surface.hudVideo` (swaps via `motion.subviewSlide`, `14pt` X).
- **Independence (`PARALLEL`):**
  - `surface.spotlight` (`560×440pt` centered) is spatially independent of `surface.hudExpanded` (`410pt` notch) so library browsing never bloats the notch.
  - `surface.miniPlayer` (`260×68pt` floating) detaches from `surface.hudExpanded` and docks back on `pip.exit`.
- **Composition (`CONTAINS`):**
  - `surface.hudExpanded (PlayerStage)` -> `comp.artwork (64×64)` + `comp.equalizer` + `comp.scrubBar` + `3× comp.iconHalo (Transport)` + `up to 4× comp.iconHalo (Video?, Output, Mini Player, Library + comp.notificationBadge)`.
  - `surface.spotlight` -> `comp.textInput` + `comp.underlineTabs` + (`comp.emptyState` `XOR` `[comp.trackRow | comp.queueRow]`) + Footer (shortcuts; no limits, no upsell).

---

## 5. Causal Decision Rules (`IF / THEN / BECAUSE` for AI Reasoning)

- **Single Primary Action Rule:** `IF` a surface presents multiple actions `THEN` render at most **one** `comp.buttonPrimary` (`#EDEDEF` fill) and demote all other actions to `comp.buttonSoft` or `comp.iconHalo` `BECAUSE` Magnetite Obsidian relies on one clear focal point.
- **Drag Duration Routing:** `IF` drag release `< 500ms` `THEN` file to `Inbox` + show `surface.dropToast` (`Saved to Inbox`, or `Saved to <plugin>` for anything that is not a song); `IF` drag hold `>= 500ms` `THEN` morph to `surface.folderHold` `BECAUSE` quick drops must be zero-friction while intentional filing needs one-motion folder targeting.
- **Source-Conditional Controls:** `IF` `track.source != .youtube` `THEN` hide `play.rectangle` (`comp.iconHalo` for `surface.hudVideo`); `IF` `track.source == .spotify || .soundcloud` `THEN` disable speed control with `"Unavailable"` label `BECAUSE` dead or non-functional controls erode trust.
- **Dual-Mode Now Playing Preemption:** `IF` `stash.state == .stopped` AND external app is playing `THEN` mirror external Now Playing (that app's icon, `Artist · playing in <App>`, moving bars; Play, Next and Previous control that app; no time bar or heart); `IF` `stash.state == .paused` `THEN` stay on stashed track; `IF` user plays a stashed track `THEN` pause external playback `BECAUSE` user's explicit stash always takes precedence over ambient background audio.
- **Live Beats Music:** `IF` music plays AND a plugin's `renderCollapsed()` sets `live: true` `THEN` its right side replaces the bars and the artwork stays `BECAUSE` a running timer matters more than the bars, while a habit count or clock does not. Anything live, or any music, also holds off `Dim` and `Hide when idle`.
- **Typing Holds the HUD:** `IF` someone has typed since the notch opened and the box still has text `THEN` it stays open until they finish, press `Esc` or click elsewhere `BECAUSE` the pointer often leaves while typing.
- **Everything Dropped Has a Place:** `IF` a drop or paste is not a song `THEN` offer it to the plugins that declare its drop type, even with Music on `BECAUSE` "unsupported" is wrong when Pocket takes it. The drop target names plugins from their manifests.
- **Up Next Is Not the Library:** `IF` a song is removed in `Up Next` `THEN` only its place in the queue goes.
- **Coach Card Holds the HUD:** `IF` the pointer is on `surface.onboardingCoach` while the HUD is expanded `THEN` count it as hover (no collapse) `BECAUSE` the card sits under the HUD and its controls would jump up mid-aim.
- **Tour Steps Judge Real Events:** `IF` a tour step waits on hover, ⌥N or a drop `THEN` advance only on `isExpanded`, `nt.toggleNotchHUD`, or a `success`/`duplicate`/`batch` toast (error keeps step 5 with a retry line) `BECAUSE` the tour teaches the real notch, not a mock.
- **Quiet Error Recovery:** `IF` `track.status == .missingFile` or `.offline` `THEN` keep exact `comp.trackRow` 2-line geometry with `folder.badge.questionmark` + `[Locate…]` or `48%` opacity + `wifi.slash` `BECAUSE` loud red/yellow alert boxes break Magnetite visual calm.

---

## 6. Forbidden Anti-Patterns (`NEVER` Invariants for Build & Audit)

- `NEVER` embed search bars, folder chip rails, or track lists inside `surface.hudExpanded` (`410pt` notch HUD).
- `NEVER` render inline `#tag` pills inside `comp.trackRow` (keep clean 2-line `Title` / `Artist · Source · Folder` rows).
- `NEVER` trigger OS System Audio Recording permission prompts (`CoreAudio Process Tap`) on first launch.
- `NEVER` gate anything but Styles behind a license: no plugin, track limit, display mode or existing Appearance setting.
- `NEVER` force-restart the app for a Sparkle update while audio is actively playing.
- `NEVER` use system blue (default `.switch` toggles, `.borderedProminent`, accent-blue fills) inside `surface.settings`; use `settings.switch` / `settings.primaryPill` and the single `settings.accent` detail tint.
- `NEVER` make drag the only way to pin a plugin in `surface.settings`; the row placement menu must offer every pin state.
- `NEVER` show the MCP bearer token in clear text at rest in `surface.settings`; it stays masked until Reveal.
- `NEVER` nest selection cards inside a grouped card in `surface.settings`, or cut a row description to one line; descriptions sit under the title and wrap to two lines.
- `NEVER` let the Settings sidebar footer and the Updates pane disagree about update status; both read `SettingsSidebar.statusLine`.
- `NEVER` draw a notch inside a Settings pane's stage content or scale stage content on a pane switch; the stage owns one `SettingsStageNotch` that stays at the top edge and morphs its size (Plugins `320 × 34` for the pin wings, else the person's collapsed size), because per-pane notches dissolving with scale `0.96` made the notch jump `12.7pt` and ghost between widths.
- `NEVER` let decoration or anything drawn past a stage take clicks: `clipShape`/`clipped` clip drawing, not hit-testing. Stages end in `.contentShape(<their clip shape>)` and wallpaper is `.allowsHitTesting(false)`, because the wallpaper blobs (1.2× the stage width) swallowed clicks in the controls column and the old rail (`SettingsHitTestTests`).
- `NEVER` lock Styles because a Mac is offline or the license service misbehaves; only Polar's own `ResourceNotFound` locks, and it never deletes a style someone made.
- `NEVER` put a style on the closed notch, tab bar, toasts or drop target: they stay on pure black. A style starts at a card (`StudioOLEDCard`) or an opened page (`styledPage`).
- `NEVER` use a fixed color (`Color.white`, `MagnetiteColor.*`) inside a card; ask `look` (`\.notchStyle`) for a role, because the card can be white, a photo or one ink.
- `NEVER` draw a colored glow around the notch; the open HUD has one plain dark shadow, and a paid style has none.
- `NEVER` let a plugin page run past the `330pt` panel; `FittingPage` sizes it to its content and scrolls the rest (`BECAUSE` a hardware notch takes ~`28pt` more, and plugins decide their own height).
- `NEVER` loop with SwiftUI (`repeatForever`, `TimelineView(.animation)`) in the notch: it re-evaluates the whole open HUD every frame, a full core for one spinner. Use `LoopingLayer` / `EqualizerLayer` (`BECAUSE` Core Animation runs in the window server). Only loops that end within seconds are exempt (`scripts/verify.sh` lists them).
- `NEVER` show a price or a buy button in a build without a shop (`StylesShop.bundled == nil`).
- `NEVER` name a plugin in onboarding tour copy or hardcode plugin IDs to drive it; read the registry, `hasDropTarget`, and toast kinds.
- `NEVER` keep the panel at `560pt` once `coach == nil`; `endTour` shrinks it back to `330pt`.
