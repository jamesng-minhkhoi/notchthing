# Design System: Magnetite Obsidian (Finalized)

**Aesthetic:** Hardware-matched Magnetite Obsidian — deep carbon black (`#050507` -> `#0D0E12`) that melts invisibly into the MacBook hardware notch, calibrated **Silver Mist (`#EDEDEF`)** typography to prevent dark-mode irradiation, borderless SF Symbol halos, and **pure monochrome restraint** where only the active album artwork brings subtle ambient color (`12%` radial glow).

---

## 1. Color & Material Tokens

| Token | Value / Rule | Usage |
|---|---|---|
| `surface.notch` | `#000000` (100% opaque) | Collapsed hardware notch wings (zero seam against bezel) |
| `surface.hud` | `linear-gradient(180deg, rgba(5,5,7,0.86) 0%, rgba(13,14,18,0.80) 100%)` + `NSVisualEffectView` (`.hudWindow`) | Locked `410pt` Expanded Notch HUD (in `470×310pt` shadow frame), Drag Toast, Folder Hold bar |
| `surface.spotlight` | `rgba(12, 12, 16, 0.82)` + `NSVisualEffectView` (`.hudWindow`) | Centered `⌥Space` / `⌘K` Spotlight Library overlay, Detached Mini-Player |
| `surface.pill` | `rgba(10, 10, 13, 0.82)` | Non-notch / external display collapsed floating pill |
| `surface.halo` | `rgba(255, 255, 255, 0.10)` (hover only) | Borderless circular hover halo behind SF Symbol controls |
| `surface.rowActive` | `rgba(255, 255, 255, 0.08)` | Selected Spotlight row |
| `border.rim` | `1px` `rgba(255, 255, 255, 0.14)` (`inset(by: 0.5)` on artwork tiles) | Refractive specular edge rim on HUD, Spotlight & Artwork |
| `border.divider` | `0.5px` `rgba(255, 255, 255, 0.08)` | Spotlight search input & tab dividers |
| `text.primary` | `#EDEDEF` (Silver Mist) | Track titles, active lyrics line, scrub fill, 4-bar equalizer |
| `text.secondary` | `#8E8E93` | Artist/channel, source label, inactive lyrics, aux icons |
| `text.muted` | `#52525B` | Placeholders, shortcut hints, missing-file secondary text |
| `tint.artworkAmbient` | Dominant artwork color at `12%` opacity radial gradient | Subtle glow behind `64×64pt` artwork in Expanded HUD |
| `semantic.success` | `#34D399` | Drop confirmation check icon |
| `semantic.warning` | `#FBBF24` | Offline / rate-limit notice |
| `semantic.error` | `#F87171` | Failed stream retry icon |


### 1B. Settings Window Palette (C2 v3 — Settings window only)

The Settings window deliberately **reverses the OLED `#000` rule**: it uses warm paper neutrals so it reads as a document, not a HUD. The notch, its preview silhouette inside the Settings stage, and every HUD surface stay pure `#000`. **One exception:** cards and opened pages wearing a paid style (§1C). Tokens live in `SettingsPalette` (`App/SettingsPrimitives.swift`).

**Stage grain:** the Settings/onboarding wallpaper carries static monochrome film grain matching the website's scene photos: additive (one `plusLighter` tile, one `plusDarker` tile), `±5.5/255` SD, the same on R, G and B, `1pt` cells, seeded `256pt` tile, never animated (`SettingsGrain`). It sits on the wallpaper only; the notch stays pure `#000`. Never use an overlay blend for it: overlay scales grain by channel brightness and reads as coloured speckle on the blue wallpaper.

| Token | Value | Usage |
|---|---|---|
| `settings.paper` | `#10120F` | Window background, sidebar, primary-pill text, ON-switch knob |
| `settings.card` | `#1A1B18` | Grouped list cards (`radius 12`, no border) |
| `settings.tile` | `#2A2B27` | `28pt` row icon tiles (`radius 8`), lifted drag chip |
| `settings.ink` | `#ECECEA` | Headings, row names, ON-switch track, selected segment, slider fill |
| `settings.inkSoft` | `ink @ 55%` | Heading line 2 (one-sentence pane description) |
| `settings.muted` | `#9C9F97` | Inline row descriptions, mode labels, section labels |
| `settings.railInactive` | `#8A8D85` | Inactive sidebar items |
| `settings.rule` | `rgba(236,236,234,0.09)` | `0.5pt` row separators (start after the icon) |
| `settings.accent` | `#F2711C` | **Single detail tint only:** pinned placement labels, drop-target wings + "Drop to pin", dragged-chip ring, the rolling accent phrase in the Plugins heading, the sidebar's update-available dot and status |
| `settings.accentSoft` | `accent @ 20%` | Targeted wing fill |
| `settings.primaryPill` | `#F5F5F4` fill, paper text, `13pt` medium, `30pt` tall, `16pt` H-pad, capsule | **At most one per pane** (e.g. "Get plugins", "Check for Updates") |
| `settings.secondaryPill` | `ink @ 8%` fill (`13%` hover), ink `12pt` medium, `26pt` tall | Every other action |
| `settings.switch` | `32×18` track; ON = ink track + `14pt` paper knob (inset 2); OFF = `ink @ 14%` track + ink knob | All Settings toggles (`.toggleStyle(.settingsSwitch)`); **never system blue** |
| `settings.segmented` | Capsules; container `ink @ 6%`; selected = ink fill + paper text | All Settings segmented controls |
| `settings.slider` | `4pt` track `ink @ 12%`, ink fill, `10pt` white thumb; value in `11pt` mono | All Settings sliders |

Type: pane heading `21pt` medium, tracking `-0.015em`, line height `26pt`, two tones (name in ink, description in `inkSoft`); row name `13pt` medium ink with its `12pt` muted description on the line below (wraps, max 2 lines, full text in tooltip; heading line 2 also wraps to 2 lines); sidebar status line `10.5pt` monospaced.

---

### 1C. Styles (cards only)

A style changes what a card is made of. The shell around the camera, the closed notch, tabs, toasts and drop target stay `#000`. Views inside a card never name a color; they ask `NotchStyle` for a role:

| Role | Use |
|---|---|
| `ink`, `sub` | Text. Always solid, at least `4.5:1` on the hardest spot of the card |
| `accent` / `gauge(token)` | Rings, bars, rulers, equalizer; `red` stays red |
| `color(token)` | Plugin color tokens, nudged until readable |
| `onInk`, `onAccent`, `onFill(token)` | Glyph on a filled control |
| `wash`, `track` | Fills and hairlines, empty part of a gauge |
| `brand` | Third-party marks, at least `3:1` |

`NotchStyle.standard` answers with the exact original values. Heatmaps use `ink`. Photos are darkened only as far as text needs, never less than `36%`. No glow, ever.

---

## 2. Typography Scale (SF Pro + Tabular Digits)

| Token | Font & Weight | Size / Line Height | Tracking | Color | Usage |
|---|---|---|---|---|---|
| `type.trackTitle` | SF Pro Display Semibold (600) | `14.5pt` / `18pt` | `-0.015em` | `#EDEDEF` | Expanded HUD & Mini-Player title (1-line tail) |
| `type.trackArtist` | SF Pro Text Regular (400) | `12.5pt` / `16pt` | `0em` | `#8E8E93` | `Artist · Source` subtitle |
| `type.spotlightInput` | SF Pro Text Regular (400) | `15pt` / `20pt` | `-0.01em` | `#EDEDEF` | `⌘K` Spotlight search input |
| `type.rowTitle` | SF Pro Text Medium (500) | `13pt` / `17pt` | `-0.005em` | `#EDEDEF` | Spotlight track row title |
| `type.rowSub` | SF Pro Text Regular (400) | `11.5pt` / `15pt` | `0em` | `#8E8E93` | `Artist · Source · Folder` |
| `type.tab` | SF Pro Text Medium (500) / Semibold (600) active | `12pt` / `16pt` | `0em` | `#8E8E93` / `#EDEDEF` | Spotlight Underline Tabs |
| `type.chip` | SF Pro Text Medium (500) | `11.5pt` / `14pt` | `0em` | `#EDEDEF` | Folder hold pills & action pills |
| `type.lyricsActive` | SF Pro Display Semibold (600) | `13.5pt` / `20pt` | `-0.01em` | `#EDEDEF` | Highlighted synced lyrics line |
| `type.lyricsInactive` | SF Pro Text Regular (400) | `12.5pt` / `20pt` | `0em` | `#8E8E93` | Surrounding lyrics lines |
| `type.timestamp` | SF Mono Regular (400, `.monospacedDigit()`) | `10.5pt` / `14pt` | `0em` | `#8E8E93` | Flanking scrub timestamps & durations |

---

## 3. Spacing Scale (4pt Base Grid)

| Token | Value | Usage |
|---|---|---|
| `space.1` | `4pt` | Tight icon gaps (`eq` bars, aux icon cluster) |
| `space.2` | `8pt` | Row vertical padding, transport button gap, pill gap |
| `space.3` | `12pt` | Collapsed notch padding, timestamp-to-scrub gap, row inner gap |
| `space.4` | `16pt` | HUD top padding, artwork-to-text gap, underline tab gap |
| `space.5` | `20pt` | HUD horizontal padding (`20pt` left/right), HUD bottom padding (`18pt`) |
| `space.6` | `24pt` | Empty state vertical breathing room |

---

## 4. Corner Radii (`.continuous` / Squircle)

| Token | Value | Usage |
|---|---|---|
| `radius.xs` | `4pt` | Collapsed `18×18pt` mini-artwork |
| `radius.sm` | `6pt` | Spotlight `30×30pt` row artwork |
| `radius.md` | `9pt` | Detached Mini-Player `44×44pt` artwork, Spotlight row highlight |
| `radius.notch` | `12pt` | Collapsed hardware notch bottom corners |
| `radius.art` | `13pt` | Expanded HUD `64×64pt` artwork |
| `radius.overlay` | `16pt` | Spotlight (`⌘K`) overlay & Detached Mini-Player window |
| `radius.hud` | `24pt` | Expanded `410pt` HUD bottom-left & bottom-right corners |
| `radius.pill` | `999pt` (Capsule) | Non-notch pill (`30pt` tall), Precision Pill Scrub, Folder Hold pills, Halo (`30×30pt`) |

---

## 5. Sizing, Hit Targets & Elevation

- **Window & Panel Dimensions:**
  - Collapsed Notch: `32pt` tall (flush with hardware notch)
  - Collapsed Floating Pill: `180×30pt` (`6pt` below screen top)
  - Expanded Player HUD: `410pt` wide (`~148pt` tall)
  - Quick-Drop Toast: `300×52pt`
  - Spotlight (`⌘K`) Overlay: `560pt` wide, max `440pt` tall
  - Detached Mini-Player: `260×68pt`
- **Hit Targets & Icons:**
  - Borderless control halo: `30×30pt` hit target (`15×15pt` SF Symbol, `18×18pt` Play/Pause)
  - Scrub track: `4pt` idle height (`7pt` on hover, `10pt` thumb dot), `16pt` invisible vertical hit area
- **Shadows:**
  - HUD / Spotlight: `0 24pt 60pt rgba(0,0,0,0.85)` + `0.5px` inner specular rim

---

## 5B. Primitive Component & State Matrix

| Component & Variant | States | Fill / Border / Text / Transform | Transition |
|---|---|---|---|
| **Button · Primary Pill** | `default`, `hover`, `pressed`, `focused`, `loading`, `disabled` | `#EDEDEF` fill, `#050608` text; `hover` `92%` opacity; `pressed` `scale(0.97)`; `focused` `2pt` Mist halo; `disabled` `35%` opacity | `motion.primitive` |
| **Button · Secondary Soft** | `default`, `hover`, `pressed`, `focused`, `compact`, `disabled` | `8%` white fill, `0.5px` `14%` rim, `#EDEDEF` text; `hover` `14%` fill / `22%` rim; `pressed` `scale(0.97)` | `motion.primitive` |
| **Icon Halo (`30×30pt`)** | `default`, `hover`, `pressed`, `active`, `disabled` | Transparent at rest; `hover` `10%` circle + `scale(1.08)` + Jiggicon; `pressed` `16%` + `scale(0.86)`; `active` `16%` circle + `#FFFFFF`; `disabled` `30%` opacity | `motion.snap` |
| **Folder / Tag Pill** | `default`, `hover`, `selected`, `dragTarget`, `removable` | `7%` white fill; `hover` `12%`; `selected` `#EDEDEF` fill + `#050608` text; `dragTarget` `14%` fill + `0.5px` `55%` rim + `scale(1.03)` | `motion.primitive` |
| **Text Input** | `default`, `focused`, `error`, `disabled` | `4%` fill, `0.5px` `12%` rim; `focused` `7%` fill + `45%` rim + `2pt` `8%` halo; `error` `6%` `#F87171` fill + `65%` `#F87171` rim | `motion.primitive` |
| **Switch Toggle (`36×20pt`)** | `off`, `on`, `disabled` | `off` `14%` track + `#EDEDEF` knob; `on` `#EDEDEF` track + `#050608` knob (`+16pt` X); `disabled` `35%` opacity | `motion.primitive` |

---

## 6. Iconography & Assets Spec

All UI icons use **monochrome SF Symbols** with **Jiggicons-style** spring micro-animations and `matchedGeometryEffect` fluid notch morphing (see [motion-system.md](motion-system.md)).

| Control / State | SF Symbol |
|---|---|
| Previous / Play / Pause / Next | `backward.fill`, `play.fill`, `pause.fill`, `forward.fill` |
| YouTube Mini-Video Toggle | `play.rectangle` |
| Synced Lyrics | `quote.bubble` |
| Audio Output Switcher | `headphones` (or `airpodspro` / `hifispeaker` dynamically) |
| Open Spotlight Library | `list.bullet` |
| Detach / Dock Mini-Player | `pip.enter` / `pip.exit` |
| Missing Local File / Offline | `folder.badge.questionmark` / `wifi.slash` |
| App Icon | Three "Plugin Faces" tiles (black / aluminium / `#F2711C` modules: eyes, music bars, timer arc, agent dot): **Paper** (default) [assets/AppIcon.icns](../assets/AppIcon.icns) + [assets/app-icon.png](../assets/app-icon.png) master; **Dusk** and **Pill** in [assets/app-icons/](../assets/app-icons/). 16/32px slots use the two-module art. Picked in Settings › Appearance › App Icon (`AppIconManager`, key `nt.appIcon`; Paper never writes to the bundle). Web: `apps/web/src/app/{favicon.ico,icon.png,apple-icon.png}`, `apps/web/public/{app-icon.png,brand-mark.png}` (header mark). |
| Menu Bar Template Icon | [assets/menubar-icon.svg](../assets/menubar-icon.svg) (`18×18pt` monochrome template) |
| Empty Stash Illustration | [assets/empty-notch-drop.svg](../assets/empty-notch-drop.svg) (`168×84` Notch-Drop SVG) |
