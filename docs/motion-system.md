# Motion System & Primitive State Transitions: Notch Music Player

**Locked Feel:** **Fluid Elastic** (`interpolatingSpring(stiffness: 260, damping: 22)`) for macro notch morphs, **Silk Apple Crossfade** (`spring(response: 0.24, dampingFraction: 0.92)`) for primitive controls, **Jiggicons-style** micro-animations on icon halos, and **18 `transitions.dev` patterns** mapped 1:1 to every component state below.

---

## 1. Motion Token Scale (SwiftUI `Animation`)

| Token | Curve / Timing | Where Used | Verification Rule |
|---|---|---|---|
| `motion.expand` | `.smooth(duration: 0.48, extraBounce: 0)` (`MagnetiteMotion.expand`) | Collapsed notch -> expanded HUD | No overshoot; zero text clipping |
| `motion.collapse` | `.smooth(duration: 0.44, extraBounce: 0)` | Expanded HUD -> collapsed notch | Never leaves stale frame |
| `motion.morph` / `motion.subviewSlide` | `sequoiaSilk` = `.smooth(duration: 0.52)` + `silkContentTransition` (`BlurDissolveModifier` opacity `0->1`, blur `2->0`, scale `1.0`) | Overview pages, sub-views, Settings panes, onboarding steps | Symmetric blur-dissolve crossfade; zero edge clipping |
| `motion.snappy` | `sequoiaSnappy` = `.smooth(duration: 0.28)` | Plugin `motion: "snappy"` preset; onboarding coach card entrance | No overshoot |
| `motion.snap` | `spring(response: 0.24, dampingFraction: 0.68)` | Jiggicons hover/tap, scrub thumb pop, like burst, selection cards (shape, App Icon) | Snappy tactile bounce; settles `< 300ms` |
| `motion.primitive` | `spring(response: 0.24, dampingFraction: 0.92)` (`PressedScaleButtonStyle`) | Buttons, Pills, Inputs, Toggles, text-link hover, ⌥N keycap dip | Critically damped, zero overshoot; `0.94×`–`0.97×` press scale |
| `motion.overlay` | `spring(response: 0.30, dampingFraction: 0.78)` | Centered Spotlight (`⌘K`) & Detached Mini-Player | Scale `0.95 -> 1.0` + opacity `0 -> 1`; not for onboarding (overshoots) |
| `motion.scrub` | `interactiveSpring(response: 0.14, dampingFraction: 0.90)` | Precision Pill Scrub tracking cursor | 1:1 cursor tracking with zero lag |
| `motion.toast` | in with the HUD transaction -> hold `3.0s` (`3.4s` error, `12s` resolving) -> `easeOut(0.18)` fade | Drop toasts (`NotchPanelController.showToast`) | Auto-dismisses; a new drop interrupts cleanly |
| `motion.digits` | Core Animation push `0.28s`, `cubic-bezier(0.2, 0.8, 0.2, 1)`, changed characters only; up when the number rises, down when it falls | Plugin text with `mono: true` or `size: "hero"` that contains a digit (`RollingDigitsText`) | Never SwiftUI `numericText` on live plugin values (CPU redraw every frame, memory growth), and never animate the HUD on `renderRevision` |

---

### 1a. Onboarding (setup window + notch tour)

Built only from the tokens above; Reduce Motion falls back as they do.

| Moment | Motion | Source |
|---|---|---|
| Setup step 1 <-> 2 | `ZStack` + `.id(step)` + `silkContentTransition` under `withAnimation(subviewSlide)`; `SettingsTextsReveal` lines (logo/counter 0, title 1, sub 2, body 3) | `OnboardingView.swift` |
| Stage preview swap (Overview <-> collapsed, notch <-> pill) | Onboarding preview transition (blur `4`, scale `0.96`) + `subviewSlide` | `OnboardingSetupStage.swift` |
| Settings pane switch | One stage-owned notch (`SettingsStageNotch`) morphs size under `morph`, top edge pinned at `0`; pane content and notch contents swap with `silkContentTransition` (blur `2`, scale `1`). Never scale stage content: a `0.96` scale about the stage centre dropped the notch `12.7pt` off the top edge | `SettingsPaneStage.swift`, `SettingsStageNotch.swift` |
| "N on" chip, step counter | `.numericText()` + `snap` | stage chip, coach card |
| Coach card in | `.opacity` + `.scale(0.96, anchor: .top)` under `sequoiaSnappy`; panel grows `330 -> 560` | `OnboardingCoachCard.swift`, `AppCoordinator+Onboarding.swift` |
| Coach card out | `easeOut(0.18)` (toast exit), panel shrinks after `200ms` | `endTour` |
| Coach step swap | `silkContentTransition` keyed by step + trust | `OnboardingCoachCard.swift` |
| Card follows HUD expand/collapse | Lives in the HUD `VStack` under `unifiedMorphHUD`: same transaction, no own animation | `NotchHUDView.swift` |
| ⌥N keycaps | dip `0.94×` with `primitive`, `140ms`, then advance | `OnboardingTour.hotkeyFired` |
| Failed drop line | `.settingsTextSwap` | coach step 5 |

---

## 2. `transitions.dev` 18-Pattern Component Mapping

| # | `transitions.dev` Pattern | App Component & State | SwiftUI / macOS Adaptation & Verification |
|---|---|---|---|
| 1 | `number-pop-in` | Typed chars in `AnimatedSearchField`, Custom Sleep `[− 45m +]` stepper/input | **Option 1 Crisp Pop-In (`260ms`)**: `+6–8pt` rise, `scale(0.70 -> 1.0)`, `blur(1.6px -> 0)` |
| 2 | `texts-reveal` | Empty Stash headline/sub, Lyrics lines reveal | Staggered `40ms` per-line blurred rise (`opacity 0->1`, `blur 2px->0`, `Y +6pt->0`) |
| 3 | `avatar-group-hover` | Folder Hold Pills (`Inbox`, `Chill`, `Work`), Tag Chips row | Distance-falloff lift (`-3pt` Y on hovered pill, `-1.5pt` neighbors) + spring return |
| 4 | `input-clear-with-dissolve` | Spotlight (`⌘K`) Search Input `×` Clear | `340ms` downward fly-out + `blur(2px)` + Mist screen glow; placeholder drops in from above |
| 5 | `like-button` | Favorite / Star Track button on HUD & Spotlight rows | Scale pop (`0.75 -> 1.18 -> 1.0`) + monochrome Silver Mist particle burst |
| 6 | `delete-with-smoky-dissolve` | Remove Track (`⌘⌫`) / Delete Folder in Spotlight | Row dissolves with upward smoky blur particles (`320ms`) then collapses row height cleanly |
| 7 | `get-pro-button` | Not used: Styles is unlocked from a plain Primary Pill in Settings, no sheen | — |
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

- **Hover Intent:** `300ms` dwell (exact notch/pill shape only, opt-out via `nmp.hoverToExpand`); **Drag-Over:** `0ms` instant expand; **Collapse Grace:** `280ms` (disabled when pinned or hover-off); **Folder Hold Reveal:** `500ms`.
- **Endless loops** (running spinner, sonar, pulse, timer glow, equalizer) are `LoopingLayer` / `EqualizerLayer`: Core Animation, no SwiftUI updates. `verify.sh` rejects `repeatForever` in the HUD.
- **Two-Finger Swipe (`nmp.twoFingerSwipe`):** Trackpad swipes are phased `.scrollWheel` events (`TrackpadSwipeModifier`), never `DragGesture` (mouse-button drags only). Hover-gated, axis-locked (`|dx| > 1.5·|dy|`), momentum ignored. Player: `deltaX > 24pt` skips one track per gesture. Overview: cards follow fingers 1:1 (edge rubber-band `×0.35`), commit to neighbour page past `55pt` with `MagnetiteMotion.morph`; Reduce Motion crossfades instead.
- **Reduce Motion (`accessibilityDisplayShouldReduceMotion`):** Degrades all elastic springs, smoky dissolves, particle bursts, and per-char pops to `150ms` opacity crossfades (`easeOut`).
- **Frame Budget (`device`):** 60fps (120fps ProMotion) across all 18 transitions, `< 2%` idle CPU.
