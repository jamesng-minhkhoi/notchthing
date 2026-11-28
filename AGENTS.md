# AI Agent Instructions — Notch Music Player

Read these before editing any file:
1. [docs/implementation-plan.md](docs/implementation-plan.md) — Pick **one** lane and edit only files owned by that lane.
2. [docs/ui-ontology.md](docs/ui-ontology.md) — Binding surface/component graph, causal `IF/THEN/BECAUSE` rules, and `NEVER` invariants.
3. [docs/design-system.md](docs/design-system.md) & [docs/motion-system.md](docs/motion-system.md) — Exact tokens, 18 `transitions.dev` mappings, and Reduce Motion rules.
4. [docs/wireframes.md](docs/wireframes.md) & [docs/prd.md](docs/prd.md) — Exact layouts, edge states, and acceptance criteria.

## Mandatory Gates
- Keep code lean (`ponytail` mindset): smallest complete diff, native macOS 14.2+ APIs first, SOLID single-responsibility (`<= 450` lines/file, no `try!`/`as!`).
- Run `./scripts/verify.sh` before finishing (also enforced by `.githooks/pre-commit`).
- Log every verified gate and observed evidence in [docs/verification-ledger.md](docs/verification-ledger.md); never mark unobserved work as `PASS`.
