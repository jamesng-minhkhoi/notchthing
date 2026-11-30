# NotchThing Web — Design System (`apps/web`)

**Direction:** Warm Light Editorial (inspired by [NotchOwl](https://www.notchowl.com/) & [Keeby](https://getkeeby.com/)) paired with NotchThing's pure `#050507` obsidian macOS hardware surfaces.
**Surface Technique (LOCKED — Option A):** **Tactile Skeuo-Minimal (Keeby / Dieter Rams)** — soft multi-layered ambient shadows, subtle `1px` top inner specular highlight (`inset 0 1px 0 rgba(255,255,255,0.9)`), physical recessed keycap buttons (`⌘K`), and gentle tactile press depth.
**Imagery Rule (LOCKED):** **Zero code/SVG fake album covers.** All track artwork uses real raster YouTube thumbnails downloaded locally into `apps/web/public/covers/` and rendered via Next.js `<Image />`. Color enters **only** through real album photography and Apple System Green (`#30D158`) live waveforms.
**Icons & Motion (LOCKED):** `lucide-react` (`1.5px` stroke) + clean monochrome brand SVGs (Apple, YouTube, Spotify, SoundCloud). `motion/react` (Framer Motion) for spring physics (`stiffness: 260, damping: 22`), `layoutId` sliding pills, and `AnimatePresence` blur-dissolve transitions. Full `prefers-reduced-motion` support.

---

## 1. Color Tokens

| Role | Token | Value | Usage |
|---|---|---|---|
| **Page Canvas** | `--bg-canvas` | `#FBFBFD` | Main page background (Apple warm off-white) |
| **Subtle Section** | `--bg-subtle` | `#F2F2F5` | Secondary chips, inset dividers |
| **Card Surface** | `--surface-card` | `#FFFFFF` | Step cards, Bento cards, FAQ container, eyebrow pills |
| **Card Border** | `--border-hairline` | `rgba(0, 0, 0, 0.08)` | `1px` crisp hairline borders |
| **Interactive Border** | `--border-strong` | `rgba(0, 0, 0, 0.14)` | Ghost buttons, draggable track chips, MacBook frame |
| **Primary Ink** | `--ink-primary` | `#111114` | Headlines, titles, primary CTA fill |
| **Secondary Ink** | `--ink-secondary` | `#63636A` | Body copy, descriptions, nav links |
| **Muted Ink** | `--ink-muted` | `#8E8E93` | System requirements note, step numbers, footer |
| **Hardware Notch** | `--notch-oled` | `#050507` | Concave-ear notch & expanded HUD fill |
| **Hardware Glass** | `--notch-glass` | `rgba(18, 20, 28, 0.92)` | Glass surface mode in interactive switcher |
| **Hardware Smoked** | `--notch-smoked` | `rgba(42, 46, 58, 0.80)` | Smoked surface mode in interactive switcher |
| **Notch Text Primary** | `--notch-text` | `#EDEDEF` | Silver Mist text inside dark macOS UI demos |
| **Notch Text Secondary** | `--notch-sub` | `#8E8E93` | Artist/meta text inside dark macOS UI demos |
| **Equalizer Accent** | `--accent-green` | `#30D158` | Apple Dark Mode System Green (live equalizer & Beta dot) |
| **Selection Ring** | `--accent-blue` | `#3B82F6` | Active tile border in Style/Surface switcher |

---

## 2. Typography (Apple Native Stack)

- **Sans:** `-apple-system, BlinkMacSystemFont, "SF Pro Display", "SF Pro Text", system-ui, sans-serif`
- **Mono:** `ui-monospace, "SF Mono", SFMono-Regular, Menlo, monospace` (`font-variant-numeric: tabular-nums` on timestamps & durations)

| Role | Size (Desktop / Mobile) | Weight | Tracking | Line Height |
|---|---|---|---|---|
| **Hero H1** | `54px` / `36px` | `700` | `-0.035em` | `1.07` |
| **Section H2** | `36px` / `28px` | `700` | `-0.03em` | `1.12` |
| **Card H3** | `17px` | `650` | `-0.015em` | `1.3` |
| **Hero Lead** | `17px` / `15.5px` | `400` | `-0.005em` | `1.55` |
| **Body / FAQ** | `13.5px`–`14.5px` | `400` | `0` | `1.55` |
| **Micro / Badge** | `11.5px`–`12px` | `500`–`600` | `0` | `1.3` |
| **Timestamp / Keycap** | `10.5px` (Mono) | `500` | `0` | `1.2` |

---

## 3. Layout, Spacing & Elevation

- **Max Content Width:** `980px` (`px-6` horizontal padding on mobile/tablet).
- **Section Vertical Rhythm:** `80px` (`py-20`) on desktop, `56px` on mobile.
- **Border Radii:**
  - MacBook Playground Frame: `22px`
  - Bento Cards: `20px`
  - Step & FAQ Cards: `18px`
  - Embedded Dark UI Previews: `12px`
  - Draggable Track Chips: `12px`
  - Primary/Ghost Buttons & Eyebrow Pills: `9999px` (full capsule)
- **Tactile Skeuo-Minimal Elevation & Materials (LOCKED):**
  - **Cards / Surfaces:** `background: linear-gradient(180deg, #FFFFFF 0%, #FAFBFD 100%)`, `border: 1px solid rgba(0, 0, 0, 0.08)`, `box-shadow: 0 1px 1px rgba(0,0,0,0.03), 0 6px 18px rgba(0,0,0,0.045), inset 0 1px 0 rgba(255,255,255,0.95)`
  - **Draggable Track Chips:** `background: linear-gradient(180deg, #FFFFFF 0%, #F7F7FA 100%)`, `border: 1px solid rgba(0, 0, 0, 0.09)`, `box-shadow: 0 1px 2px rgba(0,0,0,0.05), 0 4px 10px rgba(0,0,0,0.04), inset 0 1px 0 rgba(255,255,255,1)`
  - **Physical Keycaps (`⌘K`, `⌘⇧V`, etc.):** `background: linear-gradient(180deg, #FFFFFF 0%, #F1F1F5 100%)`, `border: 1px solid rgba(0,0,0,0.12)`, `box-shadow: 0 2px 0 rgba(0,0,0,0.09), inset 0 1px 0 #FFFFFF`
  - **Primary Pill CTA:** `background: linear-gradient(180deg, #222228 0%, #0E0E12 100%)`, `box-shadow: 0 1px 2px rgba(0,0,0,0.2), 0 6px 16px rgba(0,0,0,0.14), inset 0 1px 0 rgba(255,255,255,0.16)`
  - **Interactive Concave Notch:** `drop-shadow(0 16px 30px rgba(0, 0, 0, 0.34))`
- **Footer Links (LOCKED):** Minimal — `GitHub · Changelog · Privacy` (no X/Twitter or extra social clutter).

---

## 4. Concave-Ear Notch Geometry (Option 1 — Apple Hardware Ear)

Exact parity with `NotchEarShape` in `apps/macos/Sources/NotchThing/Notch/NotchDropHelpers.swift`:
- **Collapsed:** `w = 232px`, `h = 32px`, `topEarRadius = 7px`, `bottomRadius = 12px`
- **Drag-Over:** `w = 310px`, `h = 66px`, `topEarRadius = 9px`, `bottomRadius = 16px`, stroke `rgba(255,255,255,0.75)`
- **Expanded:** `w = 390px`, `h = 168px`, `topEarRadius = 11px`, `bottomRadius = 22px`
- **Rimless Default:** `stroke="none"` when idle/playing; subtle white rim appears only on drag-over or when selected in the Style switcher.
