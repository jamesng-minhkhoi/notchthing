# NotchThing

A native, Apple-notarized macOS 14.2+ notch platform — drag and drop music or files into your MacBook notch, monitor live AI coding agents & local account usage, run a StandBy Focus Timer, and build custom notch plugins in TypeScript with `@notchthing/sdk`.

## Repository Structure

```text
apps/
├── macos/     # Native Swift/SwiftUI macOS app (Package.swift, Sources/, Tests/)
└── web/       # Next.js marketing, download, /plugins directory & /docs site
packages/
├── sdk/       # @notchthing/sdk (v2.1) — TypeScript types, UI builders & @notchthing/sdk/testing
└── cli/       # @notchthing/cli (v2.1) — init, validate, dev & --preview browser simulator
plugins/       # Official built-in JS plugins (focus-timer, agent-monitor, file-shelf, quick-notes, world-clock)
assets/        # Shared brand SVG assets
docs/          # Product, design system, motion, UI/UX guidelines & verification ledger
scripts/       # verify.sh & release.sh (.app + signed/notarized .dmg + Sparkle .zip packager)
```

## Quick Start

```bash
# Run the macOS app
cd apps/macos && swift run NotchThing

# Run all deterministic verification gates & Swift tests (23/23)
./scripts/verify.sh

# Build signed/notarized NotchThing.app + DMG + Sparkle zip
./scripts/release.sh

# Scaffold & live-preview a notch plugin in the browser
npx @notchthing/cli init my-widget
npx @notchthing/cli dev my-widget --preview
```

## Docs

- [AI Agent Instructions](AGENTS.md) — Mandatory coding invariants, SOLID gates, and plugin-agnostic Core rules.
- [UI/UX Anti-Regression Guidelines](docs/ui-ux-guidelines.md) — Binding macOS Notch HUD layout, morphing, drag panning, and Overview card rules.
- [Product Requirements Document (PRD)](docs/prd.md) — Product scope, job stories, acceptance criteria, and interface states.
- [UI & Design System Ontology](docs/ui-ontology.md) — Deterministic Surface → Component → Token → Motion map.
- [Design System](docs/design-system.md) & [Motion System](docs/motion-system.md) — Color tokens, typography, concentric radii, and Refined Magnetic spring physics.
- [Build & Verification Spec](docs/build-spec.md) & [Implementation Plan](docs/implementation-plan.md) — Architecture, lanes, and gates.
- [Verification Ledger](docs/verification-ledger.md) — Live `PASS / FAIL / NOT_RUN` evidence log.
- Online Developer Docs & Plugin Directory: `apps/web/src/app/docs` and `apps/web/src/app/plugins`.

## Contributing

Community contributions and plugin PRs are welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request, or submit a community plugin to [notchthing-registry](https://github.com/jamesng-minhkhoi/notchthing-registry).

## License

NotchThing is dual-licensed:

- **Open Source — GNU AGPLv3 ([LICENSE](LICENSE)):** Free to use, study, modify, and contribute to under the terms of the GNU Affero General Public License v3.0. Any derivative work or modified version distributed or offered as a service must also be released under the AGPLv3 with full source code.
- **Commercial License:** If you wish to use, embed, or redistribute NotchThing (in whole or in part) in a closed-source or proprietary commercial product without AGPLv3 copyleft obligations, please open an issue or contact the maintainer for a commercial license.
