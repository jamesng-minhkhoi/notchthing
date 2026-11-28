# Motion System & Primitive State Transitions: Notch Music Player

**Locked Feel:** **Fluid Elastic** (`interpolatingSpring(stiffness: 260, damping: 22)`) for macro notch morphs, **Silk Apple Crossfade** (`spring(response: 0.24, dampingFraction: 0.92)`) for primitive controls, **Jiggicons-style** micro-animations on icon halos, and **18 `transitions.dev` patterns** mapped 1:1 to every component state below.

---

## 1. Motion Token Scale (SwiftUI `Animation`)

| Token | Curve / Timing | Where Used | Verification Rule |
|---|---|---|---|
| `motion.expand` | `interpolatingSpring(stiffness: 260, damping: 22)` + `matchedGeometryEffect` | Collapsed notch -> `410pt` Magnetite HUD | Elastic settle with slight organic bounce; zero text clipping |
| `motion.collapse` | `interpolatingSpring(stiffness: 320, damping: 26)` | Expanded HUD -> collapsed notch | Tighter return than expand; never leaves stale frame |
| `motion.subviewSlide` | `spring(response: 0.36, dampingFraction: 0.76)` + `14pt` X-offset | Player <-> Lyrics <-> Video <-> Output | Directional horizontal slide |
| `motion.snap` | `spring(response: 0.24, dampingFraction: 0.68)` | Jiggicons hover/tap, scrub thumb pop, like burst | Snappy tactile bounce; settles `< 300ms` |
| `motion.primitive` | `spring(response: 0.24, dampingFraction: 0.92)` | Buttons, Folder/Tag Pills, Text Inputs, Toggles | Critically damped, zero overshoot; `0.97×` press scale |
| `motion.overlay` | `spring(response: 0.30, dampingFraction: 0.78)` | Centered Spotlight (`⌘K`) & Detached Mini-Player | Scale `0.95 -> 1.0` + opacity `0 -> 1` |
| `motion.scrub` | `interactiveSpring(response: 0.14, dampingFraction: 0.90)` | Precision Pill Scrub tracking cursor | 1:1 cursor tracking with zero lag |
| `motion.toast` | `motion.snap` in -> `2.0s` hold -> `180ms` easeOut fade | Quick-drop `Added to Inbox` toast | Auto-dismisses; tap or new drop interrupts cleanly |

---

## 2. `transitions.dev` 18-Pattern Component Mapping

| # | `transitions.dev` Pattern | App Component & State | SwiftUI / macOS Adaptation & Verification |
|---|---|---|---|
| 1 | `number-pop-in` | Typed chars in Search/Rename Inputs, Track counts (`All (42)`), `35 / 35 Free` | **Option 1 Crisp Pop-In (`260ms`)**: `+0.52em` rise, `scale(0.70 -> 1.03 -> 1.0)`, `blur(1.6px -> 0)` |
| 2 | `texts-reveal` | Empty Stash headline/sub, Lyrics lines reveal | Staggered `40ms` per-line blurred rise (`opacity 0->1`, `blur 2px->0`, `Y +6pt->0`) |
| 3 | `avatar-group-hover` | Folder Hold Pills (`Inbox`, `Chill`, `Work`), Tag Chips row | Distance-falloff lift (`-3pt` Y on hovered pill, `-1.5pt` neighbors) + spring return |
| 4 | `input-clear-with-dissolve` | Spotlight (`⌘K`) Search Input `×` Clear | `340ms` downward fly-out + `blur(2px)` + Mist screen glow; placeholder drops in from above |
| 5 | `like-button` | Favorite / Star Track button on HUD & Spotlight rows | Scale pop (`0.75 -> 1.18 -> 1.0`) + monochrome Silver Mist particle burst |
| 6 | `delete-with-smoky-dissolve` | Remove Track (`⌫`) / Delete Folder in Spotlight | Row dissolves with upward smoky blur particles (`320ms`) then collapses row height cleanly |
| 7 | `get-pro-button` | `Unlock Unlimited Pro` Primary Pill CTA | Subtle diagonal Silver Mist specular sheen sweep on hover + `motion.primitive` press |
| 8 | `thinking-states` | Metadata & Playlist Discovery (`"Fetching metadata…"`, `"Expanding 42 tracks…"`) | Shimmer hold while fetching, then cross-blur swap into resolved title |
| 9 | `matrix-dot-loader` | Pending Drop / Buffering Stream Loader in collapsed notch wing or row | `4×4` monochrome `#EDEDEF` dot matrix in scan/pulse mode (`< 1%` CPU) |
| 10 | `card-resize` | HUD container resizing (`410pt` Player <-> `16:9` Video <-> Lyrics <-> Folder Hold) | Smooth `width`/`height` spring tween with zero content clipping |
| 11 | `notification-badge` | Newly stashed Inbox count / Up Next queue badge on Library icon | Slide-in + dot pop (`motion.snap`) when count increments |
| 12 | `text-states-swap` | Drop Toast & Status Labels (`"Fetching…"` -> `"Added to Inbox"`) | In-place blurred vertical swap (`150ms` out / `220ms` in) |
| 13 | `icon-swap` | Play↔Pause, Mute↔Unmute, Video On↔Off, Detach↔Dock (`pip.enter`↔`pip.exit`) | Cross-fade + `blur(2px)` + `scale(0.75 -> 1.0)` inside `30×30pt` halo slot |
| 14 | `skeleton-loader-and-reveal` | Async Artwork & Track Row loading after URL drop | Pulse skeleton (`linear` shimmer) -> cross-blur reveal into artwork + title |
| 15 | `tabs-sliding` | Spotlight (`⌘K`) Folder Underline Tabs (`All`, `Inbox`, `Chill`, `Work`) | `matchedGeometryEffect(id: "tabIndicator")` slides `1.5px` Mist underline smoothly |
| 16 | `shimmer-text` | `"Resolving stream…"` / `"Syncing lyrics…"` status text | Highlight band sweeps across `#8E8E93` text on a smooth loop |
| 17 | `dropdown-menu-morph` | Audio Output Switcher (`headphones`) & Speed/Sleep Timer menu | Origin-aware morph expanding directly from its `30×30pt` icon halo trigger |
| 18 | `to-do-reorder` | Up Next Queue & Folder drag-reordering | Lifted row scales `1.02×` with elevation; sibling rows spring cleanly out of the way |

---

## 3. Timing, Gestures & Accessibility Gates

- **Hover Intent:** `200ms` dwell before `motion.expand`; **Drag-Over:** `0ms` instant expand; **Collapse Grace:** `280ms`; **Folder Hold Reveal:** `500ms`.
- **Two-Finger Swipe:** `deltaX > 24pt` triggers track skip once per gesture.
- **Reduce Motion (`accessibilityDisplayShouldReduceMotion`):** Degrades all elastic springs, smoky dissolves, particle bursts, and per-char pops to `150ms` opacity crossfades (`easeOut`).
- **Frame Budget (`device`):** 60fps (120fps ProMotion) across all 18 transitions, `< 2%` idle CPU.
