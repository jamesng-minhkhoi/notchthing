# NotchThing

A native macOS notch music player where you can drag and drop YouTube, Spotify, SoundCloud links, or local audio files directly into the notch to organize and play whenever you want.

## Repository Structure

```text
apps/
├── macos/     # Native Swift/SwiftUI macOS app (Package.swift, Sources/, Tests/)
└── web/       # Marketing website source (apps/web/src/)
assets/        # Shared brand SVG assets
docs/          # Product, design system, motion, landing page & verification docs
scripts/       # verify.sh & release.sh (.app + .dmg packager)
```

## Quick Start

```bash
# Run the macOS app
cd apps/macos && swift run NotchPlayer

# Run verification gates & tests
./scripts/verify.sh

# Build installable NotchThing.app + NotchThing-1.0.0-arm64.dmg
./scripts/release.sh
```

## Docs

- [Problem Brief](docs/problem-brief.md) — Core jobs, competitive positioning, evidence status, and streaming playback architecture options.
- [Product Requirements Document (PRD)](docs/prd.md) — v1 scope, job stories, acceptance criteria, interface states, non-goals, and success metrics.
- [User Journeys](docs/user-journey.md) — End-to-end user flows across onboarding, capture, playback, Spotlight library, multi-display, and licensing.
- [UI & Design System Ontology](docs/ui-ontology.md) — Deterministic AI implementation map (Surface -> Component -> Design Token -> Motion/`transitions.dev` -> States).
- [UI/UX Design Spec](docs/design-options.md) — Locked v2 clean Apple/Magnetite direction (`410pt` Player-First HUD + Centered `⌘K` Spotlight Overlay).
- [Design System](docs/design-system.md) — Color tokens, SF Pro/Mono typography, `4pt` spacing, concentric radii, primitive component matrix, and SVG assets.
- [Motion System](docs/motion-system.md) — Fluid Elastic + Silk Apple Crossfade + Jiggicons + 18 `transitions.dev` pattern mappings and verification gates.
- [Wireframes & Screen States](docs/wireframes.md) — Structural wireframes for every notch, Spotlight, drag-drop, mini-player, and edge state.
- [Build & Verification Spec](docs/build-spec.md) — Locked macOS 14.2+ Swift/SwiftUI/`NSPanel` architecture, contract baseline, and verification gates.
- [Implementation Plan](docs/implementation-plan.md) — Phased, parallel-safe build lanes (Phase 0 Spike -> Lanes A/B/C -> E2E) for multi-session AI work.
- [Verification Ledger](docs/verification-ledger.md) — Live `PASS / FAIL / NOT_RUN` evidence log across unit, E2E device, accessibility, and Instruments gates.
