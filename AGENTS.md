# AI Agent Instructions — NotchThing

Read these before editing any file:
1. [docs/ui-ux-guidelines.md](docs/ui-ux-guidelines.md) — Binding macOS Notch HUD anti-regression guidelines (camera safe zones, unified morph, Touch Bar drag strip, 4-column Overview cards, consumer-friendly Settings).
2. [docs/ui-ontology.md](docs/ui-ontology.md) — Binding surface/component graph, causal `IF/THEN/BECAUSE` rules, and `NEVER` invariants.
3. [docs/design-system.md](docs/design-system.md) & [docs/motion-system.md](docs/motion-system.md) — Exact OLED tokens, SF Pro/Mono typography, and Refined Magnetic spring rules.
4. [docs/prd.md](docs/prd.md) & [docs/implementation-plan.md](docs/implementation-plan.md) — Product scope, lanes, and acceptance criteria.

## Repository Map
- `apps/macos/` — Native Swift/SwiftUI macOS 14.2+ host (`JavaScriptCore` plugin runtime + Local MCP server).
- `plugins/` — Official JS plugins (`focus-timer`, `agent-monitor`, `file-shelf`, `quick-notes`, `world-clock`).
- `packages/sdk/` — `@notchthing/sdk` (v2.1): declarative `ui.*` primitives, TypeScript types, and `@notchthing/sdk/testing`.
- `packages/cli/` — `@notchthing/cli` (v2.1): `init`, `validate`, `dev`, and `dev --preview` browser simulator.
- `apps/web/` — Next.js marketing, `/download`, `/changelog`, `/plugins`, and `/docs` site.

## Mandatory Gates
- **100% Plugin-Agnostic Core:** Never hardcode plugin IDs or plugin-specific layouts inside `apps/macos/Sources/`. Expose generic declarative `NotchNode` primitives and host capabilities (`processes`, `usage`, `mcp`, `storage`, `preferences`) instead.
- **Keep code lean (`ponytail` mindset):** Smallest complete diff, native macOS 14.2+ APIs first, SOLID single-responsibility (`<= 450` lines/file, no `try!`/`as!`).
- **Sync SDK & Web when adding host features:** Any new SwiftUI `NotchNode` primitive or host event must be mirrored in `packages/sdk`, `packages/cli/bin/simulator.mjs`, and `apps/web/src/app/docs/page.tsx`.
- **Sync Release Version in Web:** Whenever cutting a new macOS release tag (`vX.Y.Z`), update `LATEST_VERSION` in `apps/web/src/lib/constants.ts` (uses explicit `/releases/download/v${LATEST_VERSION}/NotchThing-${LATEST_VERSION}-arm64.dmg`).
- **Wire every advertised affordance:** Every shortcut, menu item, button, and badge shown in UI copy must have a wired handler (e.g. `Quit` must target `NSApp`).
- **Run `./scripts/verify.sh` before finishing** (enforced by `.githooks/pre-commit`) and log verified evidence in [docs/verification-ledger.md](docs/verification-ledger.md); never mark unobserved work as `PASS`.
