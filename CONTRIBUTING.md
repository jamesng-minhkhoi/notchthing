# Contributing to NotchThing

Thank you for your interest in contributing to **NotchThing**! Community bug reports, polish PRs, and feature improvements are always welcome.

## Development Setup

### macOS App (`apps/macos`)
Requires **macOS 14.2+** and **Xcode 15+ / Swift 5.10+**.

```bash
cd apps/macos
swift run NotchThing
```

Run the repository verification gates before opening a PR:

```bash
./scripts/verify.sh
```

### Marketing Website (`apps/web`)
Requires **Node.js 20+**.

```bash
cd apps/web
npm install
npm run dev
```

Verify production builds cleanly before opening a PR:

```bash
cd apps/web && npm run build
```

## Pull Request Guidelines

- Keep PRs focused on a single bug fix or feature.
- Ensure `./scripts/verify.sh` (Swift build, tests, and SOLID file-length gates) passes for macOS changes.
- Ensure `npm run build` passes with zero TypeScript or ESLint warnings for web changes.
- Do not commit secrets, local `.env` files, or build artifacts (`dist/`, `.next/`).

## Contributor License Grant (Dual Licensing)

NotchThing is dual-licensed under the **GNU Affero General Public License v3.0 (AGPL-3.0)** and a separate **Commercial License**.

By submitting a pull request, issue patch, or other contribution to this repository, you agree that:

1. Your contribution is your original work (or you have the right to submit it), and
2. You grant the NotchThing project maintainers a perpetual, worldwide, non-exclusive, irrevocable, royalty-free license to use, modify, distribute, and **relicense your contribution under both the AGPL-3.0 and any commercial license** offered by the project maintainers.

This allows the project to remain open-source for the community while sustaining official releases and commercial licensing.
