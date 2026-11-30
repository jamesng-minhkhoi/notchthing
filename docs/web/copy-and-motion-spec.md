# NotchThing Web — Copy, Motion & Verification Spec

## 1. Locked Copy Deck (Zero Placeholder / Zero Fabricated Claims)

### Navigation
- Brand: `NotchThing`
- Links: `How it works` (`/#how`), `Features` (`/#features`), `Changelog` (`/changelog`), `FAQ` (`/#faq`)
- Primary CTA: `Download Beta` (`/download`)

### Hero
- **Eyebrow:** `Free during Beta · macOS 14.2+ Apple Silicon`
- **H1:** `Save the music you find.` / `Play it from your notch.`
- **Lead:** `Drop YouTube, Spotify, SoundCloud links, or local audio files straight into your MacBook notch. Organize once, play anytime — no browser tabs required.`
- **Primary CTA:** ` Download for Mac` (`/download`)
- **Secondary CTA:** `See how it works` (`#how`)
- **Micro-trust line:** `Native Swift & SwiftUI · Zero Electron · Zero audio-capture prompts`

### How It Works (`#how`)
- **H2:** `From found to playing in one motion.`
- **Lead:** `Not just another Now Playing remote — NotchThing is a permanent, distraction-free home for the tracks you actually come back to.`
- **01 — Drop it in:** `Drag any YouTube, Spotify, SoundCloud link, or local MP3/FLAC file onto your notch — or press ⌘⇧V from any app.`
- **02 — Keep it organized:** `Press ⌘K for the centered Spotlight library. Filter instantly, group into folders, and drag rows to reorder your queue.`
- **03 — Play from the notch:** `Hover to expand, scrub the timeline, pin it open, or switch to mini video & audio outputs without opening a browser tab.`

### Features (`#features`)
- **H2:** `Built to feel like Apple shipped it.`
- **Lead:** `Pure Swift, SwiftUI, and AppKit. Concave hardware ears that melt into your MacBook bezel — or a floating pill on external monitors.`
- **Card 1:** `Spotlight Library & Liquid Reorder` — `Keep the notch player-first and uncluttered. Open ⌘K whenever you want to search 500+ tracks in under 50ms or drag rows to reorder.` *(Hosts `SpotlightDemo`)*
- **Card 2:** `Tailor every pixel` — `Switch between Auto, Hardware Notch, or Floating Pill. Tune width, height, corner roundness, OLED vs. Glass surface, and hover timing.` *(Hosts `StyleCustomizerDemo`)*
- **Sources Strip:** `YouTube & Mixes`, `Spotify Links`, `SoundCloud`, `Local Audio (MP3 · M4A · WAV · FLAC)`

### FAQ (`#faq`)
1. *Does NotchThing work on external monitors or non-notched Macs?* → `Yes. In Auto mode, NotchThing hugs your MacBook's hardware notch and switches to a clean Floating Pill on non-notched displays (with Left, Center, or Right alignment).`
2. *Why doesn't it ask for Screen or Audio Recording permission?* → `NotchThing uses native playback adapters and reactive equalizers instead of system-wide audio process taps, so you get zero invasive macOS permission dialogs.`
3. *Where is my music library stored?* → `100% locally on your Mac in JSON. No account required, no cloud lock-in, and you can export to JSON or M3U anytime.`
4. *How much does NotchThing cost?* → `NotchThing is completely free during Beta while we refine playback and macOS polish.`

### Closing CTA & Footer
- **H2:** `Your music, right where you look.`
- **Lead:** `Free Beta for macOS 14.2+ (Apple Silicon). Install in 10 seconds.`
- **CTA:** ` Download NotchThing.dmg` (`/download`)
- **Footer:** `NotchThing — Built natively for macOS` · Links: `GitHub`, `Changelog`, `Privacy` · `macOS 14.2+ · Local-first · Free Beta`

---

## 2. Motion & Micro-Interaction Contract

| Interaction | Curve / Timing | Reduced Motion Fallback |
|---|---|---|
| **CTA & Chip Press** | `scale(0.97)` · `150ms cubic-bezier(0.22, 1, 0.36, 1)` | Opacity shift only |
| **Notch Morph (Collapsed ↔ Drag ↔ Expanded)** | `240ms cubic-bezier(0.22, 1, 0.36, 1)` | `150ms ease-out` opacity |
| **Apple Green Equalizer** | `0.85s ease-in-out infinite alternate` (`scaleY(0.4 -> 1)`) | Static resting bars |
| **Spotlight Row Reorder** | Smooth spring transform on siblings + `1.02×` lift on dragged row | Instant swap, no scale |
| **Audio Preview** | Strictly user-initiated on click; `150ms` gain ramp to prevent clicks | Unchanged (opt-in only) |
| **Page Scroll** | Static by default — NO scroll-jacking, NO parallax, NO autoplay video | Static |

---

## 3. One-Shot Build Verification Gates

Before shipping `apps/web`:
1. `cd apps/web && npm run build` exits `0` with zero TypeScript or ESLint errors.
2. All 4 routes (`/`, `/changelog`, `/privacy`, `/download`) build and render cleanly.
3. Interactive checks in browser:
   - Dragging a track chip onto the hero notch expands & switches track; clicking Play toggles optional Web Audio loop cleanly; scrubbing updates timestamp.
   - Typing in `SpotlightDemo` filters rows live; dragging a row reorders it cleanly.
   - Clicking `Auto / Notch / Pill` and `OLED / Glass / Smoked` in `StyleCustomizerDemo` updates the live mini preview.
4. Responsive check at `375px` (mobile) and `1440px` (desktop): zero horizontal overflow.
5. Repo root `./scripts/verify.sh` remains `PASS`.
