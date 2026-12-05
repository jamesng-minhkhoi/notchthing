# NotchThing Web — Architecture, Routes & Interactive Component Spec

**Stack:** Next.js 15 (App Router) · React 19 · TypeScript (`strict: true`) · Tailwind CSS v4 · `@vercel/analytics`
**Root Directory (Vercel):** `apps/web`
**Download Source:** GitHub Releases (`https://github.com/jamesng-minhkhoi/notchthing/releases/latest`)

---

## 1. File Map (`apps/web/src/`)

```text
apps/web/src/
├── app/
│   ├── globals.css                 # Warm Light tokens, eq-bar keyframes, reduced-motion
│   ├── layout.tsx                  # Metadata (SEO/OG/Twitter), JSON-LD SoftwareApplication, <Analytics />
│   ├── page.tsx                    # Main Landing Page (/)
│   ├── changelog/
│   │   └── page.tsx                # Release timeline (/changelog)
│   ├── privacy/
│   │   └── page.tsx                # Local-first privacy guarantee (/privacy)
│   └── download/
│       └── route.ts                # HTTP 307 redirect -> latest GitHub Release .dmg (/download)
├── components/
│   ├── Navbar.tsx                  # Sticky minimal header (brand, links, Download Beta)
│   ├── Footer.tsx                  # Quiet footer (GitHub, Changelog, Privacy, macOS 14.2+)
│   ├── NotchPlayground.tsx         # Interactive Hero: concave-ear notch + drag-drop + scrub + soft Web Audio
│   ├── SpotlightDemo.tsx           # Interactive ⌘K Bento: live search filter + drag-to-reorder rows
│   ├── StyleCustomizerDemo.tsx     # Interactive Bento: Auto/Notch/Pill + OLED/Glass/Smoked live switcher
│   └── LandingSections.tsx         # How It Works (3 steps), Sources Strip, FAQ Accordion/List, Closing CTA
└── lib/
    ├── audioPreview.ts             # Zero-dependency Web Audio API soft ambient lofi chord loop (user-initiated only)
    └── constants.ts                # Download URL, GitHub URL, version string, demo tracks, changelog entries
```

---

## 2. Interactive Playground Contracts

### A. Merged Sticky macOS Header + Multi-Plugin Interactive Notch Hero *(LOCKED — v2.1 Platform-First)*
- **Pattern:** The browser viewport *is* the MacBook screen — native `32px` edge-to-edge macOS menu bar with a live concave-ear NotchThing hanging flush from `top: 0`.
- **Sticky macOS Top Menu Bar (`32px`, `top: 0`, `backdrop-blur-2xl`):**
  - Left: ``, bold `NotchThing`, regular-weight menu items (`How it works`, `Features`, `Plugins`, `Changelog`, `FAQ`) with `4px` rounded `hover:bg-black/[0.08]` macOS selection pills.
  - Center (`position: fixed; top: 0; left: 50%`): Live concave-ear **NotchThing** with **NotchOwl-style Top Pill Switcher** (`Music · Focus · Agent · Shelf`) inside the expanded HUD so visitors can experience the modular platform immediately.
  - Right: `Download`, opt-in Sound toggle, monochrome Wi-Fi / Battery / Control Center status icons, and live macOS date/time.
- **Hero Stage (Platform-First):**
  - Headline: *"Turn your Mac's notch into anything."*
  - Lead: *"Start with Music Stash, Focus Timer, File Shelf, or AI Agent status — or build your own native macOS notch plugin in TypeScript."*
  - Interactive `/plugins` directory backed by live ISR (`5m`) from `jamesng-minhkhoi/notchthing-registry/main/registry.json` with `notchthing://install/<id>` deep links + `public/appcast.xml` for Sparkle 2 auto-updates.
  - Upward cue pill (`↑ Your top bar is live — hover the notch or drag a track into it`).
  - Centered 2-line H1 + concise lead + ` Download for Mac` CTA + `Expand top notch ↑` button.
  - **Draggable Track Dock:** 3 sample cards (`YouTube`, `Lofi Radio`, `Local FLAC`) that visitors drag straight up into the sticky header notch (or click to play).
  - **Interactive Controls:** Hover (`180ms` dwell) or click to expand; `⏮ / ⏸ / ⏭`; interactive scrub bar; opt-in Web Audio ambient chord loop.

### B. `SpotlightDemo.tsx` (Bento Card 1 — Spotlight Library & Liquid Reorder)
- **Capabilities:**
  1. **Live Search Input:** Typing filters 4–5 demo tracks by title, artist, source, or `#tag` in real time.
  2. **Pointer Drag-to-Reorder:** Grab any row vertically to reorder with smooth spring feel (matching `SpotlightReorderList` in the macOS app) when search is empty.
  3. **Keyboard Hint Bar:** Footer displays `↵ Play · ⌘↵ Next · ≡ Reorder`.

### C. `StyleCustomizerDemo.tsx` (Bento Card 2 — Tailor Every Pixel)
- **Capabilities:**
  1. **Live Mini MacBook Top Preview** at the top of the dark card.
  2. **Style Switcher:** `Auto` / `Notch` (concave ears) / `Pill` (floating capsule with top gap).
  3. **Surface Switcher:** `OLED` (`#050507`) / `Glass` (`rgba(18,20,28,0.92)`) / `Smoked` (`rgba(42,46,58,0.80)`).
  4. **Rim Switcher:** `None` (default) / `Subtle`.

### D. Locked Lower-Section Layout Blueprint *(LOCKED)*
- **Section 2 — How It Works (`2B` Interactive Stepper Stage):** 3 clickable step tabs (`01 Drop it in`, `02 Keep it organized`, `03 Play from the notch`) driving coded interactive mini-scenes with `BlurDissolve` (`opacity 0->1`, `blur 5px->0`, `scale 0.98->1.0`) transitions matching the macOS app.
- **Section 3 — Feature Showcase (`3B` Full-Width 50/50 Split Cards):**
  - Split Card 1: Copy Left / Live Interactive `⌘K` Spotlight (search + drag-to-reorder) Right.
  - Split Card 2: Live Interactive Style Customizer (`Notch / Floating Pill`, `OLED / Glass / Smoked`, `None / Subtle` rim) Left / Copy Right.
  - Followed by unified Supported Sources + Global Keyboard Shortcuts Spec Dock.
- **Section 4 — FAQ & Closing Banner (`5B`):** 2-column open FAQ grid (no maker note) + bold pure-black `#050507` rounded closing CTA card echoing the hardware notch with Apple Green equalizer and white ` Download NotchThing.dmg` pill.
- **Mobile (`<768px`):** Compact tap-to-expand Notch pill stays centered in the sticky top bar; nav links collapse cleanly; split cards stack vertically with full touch ergonomics.
- **Motion Level:** Subtle Apple-grade motion (fluid spring on sticky notch, blur-dissolve on stepper tabs, `0.97×` press scale, zero scroll-jacking, full `prefers-reduced-motion` support).

---

## 3. Route Contracts

- **`/` (`page.tsx`):** Static prerendered Warm Light landing page with merged Sticky macOS Header + Interactive Notch.
- **`/download` (`download/page.tsx`):** Dedicated thank-you & 2-step Beta install guide page (direct `.dmg` download button to GitHub Releases + `"1. Drag NotchThing.app into Applications"` + `"2. Right-click → Open on first Beta launch"` + macOS 14.2+ Apple Silicon requirements).
- **`/changelog` (`changelog/page.tsx`):** Clean vertical timeline starting with `v1.0.0 Beta`.
- **`/privacy` (`privacy/page.tsx`):** Plain-English local-first commitment.
- **`/opengraph-image` (`opengraph-image.tsx`) & `/icon.png` · `/apple-icon.png` · `/favicon.ico`:** Auto-generated 1200×630 Concave Notch OG card (embeds `public/app-icon.png`) + "Plugin Faces" app icon files in `src/app/`; `metadataBase` resolved via `NEXT_PUBLIC_SITE_URL` / `VERCEL_URL`.

---

## 4. SEO & Structured Data (`layout.tsx`)
- Canonical `<title>` & `<meta description>`
- OpenGraph (`type: "website"`) & Twitter (`summary_large_image`)
- `application/ld+json` `SoftwareApplication` schema (`operatingSystem: "macOS 14.2+"`, `applicationCategory: "MusicApplication"`, `offers: { price: "0", priceCurrency: "USD" }`).
