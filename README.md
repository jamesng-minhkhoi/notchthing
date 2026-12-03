<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="./assets/hero-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="./assets/hero-light.svg">
    <img alt="NotchThing macOS Notch HUD showing Overview cards for Now Playing, Focus, Agents, and Habits" src="./assets/hero-dark.svg" width="840">
  </picture>

  <p><strong>An Apple-notarized macOS notch host for music, AI coding agents, focus timers, file drops, and TypeScript plugins.</strong></p>

  <p>
    <a href="https://github.com/jamesng-minhkhoi/notchthing/releases/latest"><img src="https://img.shields.io/badge/release-v2.4.4-238636?style=flat-square&labelColor=202020" alt="Release v2.4.4"></a>
    <a href="#quickstart"><img src="https://img.shields.io/badge/macOS-14.2%2B%20Apple%20Silicon-444444?style=flat-square&labelColor=202020" alt="macOS 14.2+ Apple Silicon"></a>
    <a href="#security--scope"><img src="https://img.shields.io/badge/Apple-Signed%20%26%20Notarized-444444?style=flat-square&labelColor=202020" alt="Apple Signed and Notarized"></a>
    <a href="#build-a-plugin"><img src="https://img.shields.io/badge/SDK-%40notchthing%2Fsdk%20v2.1-444444?style=flat-square&labelColor=202020" alt="NotchThing SDK v2.1"></a>
    <a href="#license"><img src="https://img.shields.io/badge/license-AGPLv3%20%2F%20Commercial-444444?style=flat-square&labelColor=202020" alt="AGPLv3 and Commercial License"></a>
  </p>

  <p>
    <a href="#quickstart">Quickstart</a> ·
    <a href="#whats-inside">What's Inside</a> ·
    <a href="#comparison">Comparison</a> ·
    <a href="#build-a-plugin">Build a Plugin</a> ·
    <a href="#architecture--verification">Architecture</a> ·
    <a href="#faq">FAQ</a>
  </p>
</div>

---

## Quickstart

### Install on macOS (14.2+, Apple Silicon)

1. Download the latest macOS `.dmg` via [notchthing.vercel.app/download/latest](https://notchthing.vercel.app/download/latest) (or [GitHub Releases](https://github.com/jamesng-minhkhoi/notchthing/releases/latest) / [notchthing.vercel.app/download](https://notchthing.vercel.app/download)).
2. Drag **NotchThing.app** into `Applications` and open it. Signed and notarized by Apple with zero Gatekeeper warnings.
3. Press `⌥N` anywhere to toggle the notch, or drop audio files and links onto the top bezel.

### Build from Source

```bash
git clone https://github.com/jamesng-minhkhoi/notchthing.git
cd notchthing/apps/macos && swift run NotchThing
```

## What's Inside

<p align="center">
  <img src="./assets/features-strip.svg" width="840" alt="NotchThing built-in modules: Music Stash, AI Agent Monitor, Focus Timer, Habit Tracker, Pocket, Quick Notes, and World Clock">
</p>

<details>
<summary>All 6 Built-in Plugins, Shortcuts &amp; Shell Presets</summary>

| Module | Capabilities | Key Primitive |
| :--- | :--- | :--- |
| `agent-monitor` (**Agents**) | Process scanner + Local MCP `127.0.0.1:41920` + Live/Usage quota bars | `processes`, `mcp` |
| `focus-timer` (**Focus**) | 15m/25m/45m/60m presets, StandBy dial, auto-pause on `system:sleep` | `ui.ring` |
| `habit-tracker` (**Habits**) | 26-week heatmap, streaks, Cards / Today List / Heatmap Hero views | `ui.heatmap`, `ui.pager` |
| `file-shelf` (**Pocket**) | Smart Drop Router with native macOS drag-out thumbnails | `ui.fileTiles` |
| `quick-notes` (**Notes**) | Persistent scratchpad with one-click clipboard copy | `ctx.storage` |
| `world-clock` (**Clock**) | Remote time zones with day/night sun &amp; moon icons | `ctx.preferences` |

**Shortcuts:** `⌥N` toggle notch · `Esc` collapse · `⌘K` Spotlight library · `⌘⇧V` quick-stash URL · `⌘,` settings · `⌘Q` quit  
**Shell Presets:** Halo Lumina · Obsidian Precision · Liquid Glass · Stealth Mono

</details>

## Comparison

| Feature | Typical Notch Apps | NotchThing (`v2.4.4`) |
| :--- | :--- | :--- |
| **Custom Widgets** | Hardcoded built-in tabs | Sandboxed `JavaScriptCore` + `@notchthing/sdk` TypeScript UI |
| **AI Coding Agents** | Not supported | Passive process detection + Local MCP JSON-RPC 2.0 (`:41920`) |
| **Non-Notch Macs** | Hidden on external displays | Floating Pill mode (pin left, center, or right) |
| **OS Permissions** | Screen Recording / Audio Tap | Zero telemetry, 100% local JSON, zero capture prompts |

## Build a Plugin

Scaffold, validate, and preview a plugin in your browser without Xcode:

```bash
npx @notchthing/cli init my-widget
npx @notchthing/cli dev my-widget --preview   # Live browser simulator
npx @notchthing/cli validate my-widget        # Check manifest & permissions
```

```js
// Classic ES2022 script executed directly in JavaScriptCore (no import/export)
definePlugin({
  initialState: { count: 0 },
  renderCollapsed: (s) =>
    s.count > 0 ? { right: ui.text(`Count: ${s.count}`, { mono: true }) } : null,
  renderCard: (s) =>
    ui.vstack({ align: "center", spacing: 8 }, [
      ui.ring(Math.min(1, s.count / 10), { color: "green", size: 62, label: String(s.count) }),
      ui.orb({ icon: "plus", variant: "neutral", actionId: "inc" }),
    ]),
  renderExpanded: (s) =>
    ui.hstack({ align: "center", spacing: 12 }, [
      ui.text(String(s.count), { size: "hero", mono: true, color: "green" }),
      ui.spacer(),
      ui.orb({ icon: "plus", variant: "amber_solid", actionId: "inc" }),
    ]),
  onAction(id, _payload, ctx) {
    if (id === "inc") ctx.setState({ count: ctx.state.count + 1 });
  },
});
```

## Architecture & Verification

`apps/macos/Sources/` never hardcodes plugin IDs. Plugins run in isolated `JavaScriptCore` contexts (250ms budget) and emit declarative `NotchNode` trees rendered natively in SwiftUI.

<p align="center">
  <img src="./assets/architecture-flow.svg" width="840" alt="NotchThing architecture pipeline from TypeScript SDK to JavaScriptCore sandbox to SwiftUI Notch HUD">
</p>

| Command | What It Runs |
| :--- | :--- |
| `./scripts/verify.sh` (`make verify`) | Doc/asset checks, Swift SOLID (`<=450` LOC, no `try!`/`as!`), UI invariants, Swift tests |
| `make test` | `swift test` in `apps/macos` and `npm test` in `packages/sdk` |
| `make validate` | Validates every plugin in `plugins/*/` |
| `make sim PLUGIN=habit-tracker` | Opens a built-in plugin in the browser simulator |

## Security & Scope

- **Sandbox:** Pure ES2022 JS inside isolated `JavaScriptCore` contexts (zero native `.dylib` loading), Keychain storage for `secret` preferences, and SHA-256 checksums for community plugins.
- **Scope Limits:** Targets macOS 14.2+ on Apple Silicon with 100% local JSON storage. No cloud sync, no Windows/Linux builds, and no system-wide audio capture.

## FAQ

<details>
<summary>Frequently Asked Questions</summary>

**Does NotchThing work on Macs without a notch?**  
Yes. It switches to a Floating Pill on external monitors or non-notch Macs (pin left, center, or right in Settings).

**Where is my data stored?**  
100% locally in your Mac's Application Support folder as plain JSON (with JSON and M3U export). Zero telemetry.

**Does it require Screen Recording or System Audio permissions?**  
No. NotchThing never asks for Screen Recording or System Audio permissions.

</details>

PRs and plugins are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md), [SECURITY.md](SECURITY.md), or submit plugins to [notchthing-registry](https://github.com/jamesng-minhkhoi/notchthing-registry). Docs live in [`docs/`](docs/prd.md) and [notchthing.vercel.app/docs](https://notchthing.vercel.app/docs).

## License

Dual-licensed under **GNU AGPLv3** ([LICENSE](LICENSE)) and a **Commercial License** (open an issue for proprietary distribution).
