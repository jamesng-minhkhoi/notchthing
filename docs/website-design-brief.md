# NotchThing — Marketing Website Design Brief & Reference Spec

**Status:** Design review (ready for browser direction approval)
**Product:** NotchThing — Native macOS notch & floating-pill music stash and player
**Target Directory:** `apps/web/` (Next.js App Router + Tailwind CSS, Vercel-ready)
**Repository:** `https://github.com/jamesng-minhkhoi/notchthing`

---

## 1. Locked Decisions (From User Alignment)

| Decision | Locked Choice |
|---|---|
| **Brand Name** | **NotchThing** |
| **References** | [NotchOwl](https://www.notchowl.com/) & [Keeby](https://getkeeby.com/) — ultra-clean indie macOS craft, generous whitespace, sharp single-sentence value prop, interactive hero, zero SaaS clutter |
| **Theme Exploration** | Compare **Direction 1 (Warm Light Editorial — NotchOwl/Keeby)** vs. **Direction 2 (Obsidian Dark — Native Magnetite)** in browser before build |
| **Pricing** | **Free during Beta** — omit pricing table for now; surface `"Free during Beta · macOS 14.2+ Apple Silicon"` cleanly beside the download CTA |
| **Hero Experience** | **Interactive Live Notch Demo** (drag-and-drop sample YouTube/SoundCloud/local chips onto a real concave-ear notch, hover/click to expand & play) + **"Download for Mac"** (`.dmg`) |
| **Web Stack** | **Next.js (App Router) + Tailwind CSS** inside `apps/web/` |

---

## 2. Reference Analysis (`notchowl.com` & `getkeeby.com`)

### What makes NotchOwl & Keeby feel unmistakably "indie Apple craft"
1. **Uncluttered single-column rhythm:** Generous vertical breathing room (`96–140px` between sections), centered narrow hero copy (`max-width: 640px`), and zero decorative background blobs or neon SaaS gradients.
2. **Immediate tactile proof in the hero:** Instead of generic stock illustrations, the hero lets the visitor *touch* the product (drag a link into the notch, toggle Collapsed ↔ Expanded, hear/see the live Apple Green `#30D158` waveform).
3. **Honest, native macOS signals:** Explicitly states `"Native Swift & SwiftUI"`, `"Zero Electron"`, `"Zero audio-capture permission prompts"`, `"Local library stored on your Mac"`, and `"macOS 14.2+ · Apple Silicon"`.
4. **Zero fabricated social proof:** No fake 5-star counts, invented user numbers, or placeholder testimonials. Let the crafted product UI carry 100% of the trust.

---

## 3. Page Architecture (7 Clean Sections)

1. **Minimal Sticky Header:**
   - Wordmark (`NotchThing` + crisp waveform emblem), 3 quiet links (`How it works`, `Features`, `FAQ`), single primary pill CTA (`Download Beta`).
2. **Interactive Hero:**
   - Eyebrow pill: `Free Beta · macOS 14.2+ · Apple Silicon`
   - Headline: **Save the music you find. Play it from your notch.**
   - Subheadline: *Drop YouTube, Spotify, SoundCloud links, or local audio files straight into your MacBook notch. Organize once, play anytime—no browser tabs required.*
   - Primary CTA: **Download for Mac** (`.dmg`) + secondary link `Try the live notch below ↓`
   - **Live MacBook Top-Bezel Playground:** Real concave-ear Apple Hardware Notch (`topEarRadius` SVG) + draggable sample chips (`YouTube Lofi`, `SoundCloud Mix`, `Local FLAC`) that visitors can drag into the notch or click to drop, expand, pause/play, and scrub.
3. **3-Step Workflow (`How it works`):**
   - `01 Drop it in` → `02 Keep it organized` → `03 Play from the notch` — clean visual cards showing the real capture-to-playback loop.
4. **Feature Bento (Focused, Not Bloated):**
   - **Spotlight Library (`⌘K`)** with liquid drag-to-reorder rows
   - **Notch or Floating Pill** (adapts to MacBook notch & external displays, customizable in Settings)
   - **Native macOS Craft** (Swift 6 / SwiftUI / AppKit, `< 120MB` RAM, zero audio-capture prompts, hardware media keys)
   - **Quick-Paste (`⌘⇧V`) & Gestures** (two-finger swipe to skip, pin open, hover or click mode)
5. **Works With Your Sources:**
   - Clean monochrome row: `YouTube`, `Spotify`, `SoundCloud`, `Local Audio (MP3, M4A, WAV, FLAC)` with honest provider note.
6. **Concise FAQ (5 Real Questions):**
   - Supported sources, non-notched / external monitors, privacy & local storage, why no audio-capture permission is needed, and Beta pricing.
7. **Final Download CTA & Quiet Footer:**
   - Centered closing headline (`Your music, right where you look.`), `Download for Mac`, GitHub link, and macOS 14.2+ note.

---

## 4. Two Visual Directions for Browser Review

| Token | Direction 1: Warm Light Editorial *(NotchOwl / Keeby)* | Direction 2: Magnetite Obsidian Dark *(Native App)* |
|---|---|---|
| **Canvas** | `#FBFBFD` (Apple off-white) | `#060609` (Magnetite Obsidian) |
| **Surface** | `#FFFFFF` with `1px solid rgba(0,0,0,0.08)` | `#111117` with `1px solid rgba(255,255,255,0.09)` |
| **Primary Ink** | `#111114` | `#EDEDEF` (Silver Mist) |
| **Secondary Ink** | `#6E6E73` | `#8E8E93` |
| **Notch Hero Contrast** | Pure `#000000` concave notch pops dramatically against light canvas | Seamless `#000000` notch framed by subtle MacBook bezel glow |
| **Live Equalizer Accent** | `#30D158` (Apple System Green) | `#30D158` (Apple System Green) |
