<div align="center">
  <a href="https://notchthing.vercel.app">
    <img src="./assets/readme/hero.png" width="880" alt="Turn your Mac's notch into anything. Seven plugins to start. Build the rest. The open notch shows the Overview: Now Playing, a Focus ring at 24:59, AI agents, and a habit heatmap.">
  </a>

  <p>
    <a href="https://notchthing.vercel.app/download"><img src="https://img.shields.io/badge/Download%20for%20Mac-v2.4.10-F2711C?style=for-the-badge&labelColor=10120F&logo=apple&logoColor=ECECEA" alt="Download NotchThing v2.4.10 for Mac"></a>
    <a href="https://notchthing.vercel.app/plugins"><img src="https://img.shields.io/badge/Browse%20plugins-1A1B18?style=for-the-badge&labelColor=1A1B18" alt="Browse plugins"></a>
  </p>

  <sub>macOS 14.2+ on Apple Silicon · free and open source · signed and notarized<br>
  <a href="https://notchthing.vercel.app">Website</a> · <a href="https://notchthing.vercel.app/docs">Docs</a> · <a href="https://notchthing.vercel.app/changelog">Changelog</a></sub>
</div>

<br>

<p align="center">
  <img src="./assets/readme/plugins.png" width="880" alt="Seven plugins to start, each shown as its collapsed notch: Music Stash, Focus Timer, AI Agent Monitor, Habit Tracker, Pocket, Quick Notes, World Clock, and a slot for your own plugin.">
</p>

## Install

1. Download the latest `.dmg` from [notchthing.vercel.app/download](https://notchthing.vercel.app/download) or [GitHub Releases](https://github.com/jamesng-minhkhoi/notchthing/releases/latest).
2. Drag **NotchThing.app** into `Applications` and open it.
3. The welcome window and a short tour of the notch walk you through setup. After that, hover over the notch or press `⌥N` to open it.

No coding needed. Turn plugins on in **Settings → Plugins** and drag one onto the notch to pin it.

<p align="center">
  <img src="./assets/readme/layout.png" width="880" alt="Pin anything to either side: Focus on the left of the camera, Claude Code on the right, Music Stash being dragged in. Any display: a Floating Pill set to Left, Center, or Right on screens without a notch.">
</p>

<details>
<summary><b>Shortcuts and settings</b></summary>
<br>

| | |
| :--- | :--- |
| `⌥N` | Open or close the notch |
| `⌘K` / `⌥Space` | Quick search |
| `⌘⇧V` | Paste a link from the clipboard |
| `Esc` · `⌘,` · `⌘Q` | Collapse · Settings · Quit |

**Appearance** sets the shell style (Halo Lumina, Obsidian Precision, Liquid Glass, Stealth Mono), surface, border, size, and app icon. **Behavior** sets hover, collapse, and two-finger swipe. **Displays** sets the Floating Pill alignment, horizontal offset, and when to hide. `⌥N` and Direct Paste need Accessibility access, which you can turn on from Settings.

</details>

<br>

<p align="center">
  <img src="./assets/readme/build.png" width="880" alt="Build the rest. Plain JavaScript in, native SwiftUI out. A definePlugin counter renders as a collapsed notch reading Count: 3 and an Overview card with a green ring.">
</p>

```bash
npx @notchthing/cli init my-widget
npx @notchthing/cli dev my-widget --preview   # live preview in your browser
npx @notchthing/cli validate my-widget        # check manifest and permissions
```

Rather have AI write it? Point Claude Code, Codex, or Cursor at [`/llms.txt`](https://notchthing.vercel.app/llms.txt). The [docs](https://notchthing.vercel.app/docs) cover every `ui.*` primitive, and [notchthing-registry](https://github.com/jamesng-minhkhoi/notchthing-registry) is where you share a plugin.

## Built around your checklist

<table>
  <tr><td>＋ <b>Seven optional defaults.</b> Disable anything for 0% CPU.<br><sub><code>others</code> Hardcoded tabs. Wait months for new widgets.</sub></td></tr>
  <tr><td>＋ <b>One-click registry</b> with SHA-256 verified plugins.<br><sub><code>others</code> Bundled features you can't swap out.</sub></td></tr>
  <tr><td>＋ <b>Sandboxed JS/TS SDK</b> with a live browser simulator.<br><sub><code>others</code> Closed source, no plugin SDK or simulator.</sub></td></tr>
  <tr><td>＋ <b>Local MCP</b> on 127.0.0.1:41920 and /llms.txt built in.<br><sub><code>others</code> No local MCP bridge or agent status protocol.</sub></td></tr>
</table>

## Questions, answered plainly

<details>
<summary><b>Do I have to know how to code?</b></summary>
<br>Not at all. Install NotchThing and pick from the built-in defaults or one-click community plugins in Settings. No terminal needed.
</details>

<details>
<summary><b>Does it work on Macs without a notch?</b></summary>
<br>Yes. NotchThing switches to a Floating Pill on external monitors or non-notch Macs, and you can pin it left, center, or right in Settings.
</details>

<details>
<summary><b>Is it safe for work Macs and battery life?</b></summary>
<br>Official releases are signed and notarized. NotchThing does not request Screen Recording or System Audio permissions, and disabled plugins use 0% CPU.
</details>

## For contributors

<p align="center">
  <img src="./assets/readme/architecture.png" width="880" alt="How it fits together: your plugin.js runs in a JavaScriptCore sandbox with only the permissions you grant, returns a declarative NotchNode tree, and the host draws it natively in SwiftUI. Agents push status over local MCP on 127.0.0.1:41920.">
</p>

| Path | Contents |
| :--- | :--- |
| `apps/macos/` | Swift/SwiftUI host, plugin runtime, local MCP server |
| `plugins/` | The seven official plugins |
| `packages/sdk/` · `packages/cli/` | `@notchthing/sdk` and `@notchthing/cli` |
| `apps/web/` | [notchthing.vercel.app](https://notchthing.vercel.app) |

Run `./scripts/verify.sh` before you commit. `make test`, `make validate`, and `make sim PLUGIN=<id>` run the tests, check every plugin, and open one in the browser simulator. See [CONTRIBUTING.md](CONTRIBUTING.md), [SECURITY.md](SECURITY.md), and [`docs/`](docs/prd.md). The README illustrations are HTML in [`assets/readme/src/`](assets/readme/src); edit one and run `./render.sh`.

## License

Dual-licensed under **GNU AGPLv3** ([LICENSE](LICENSE)) and a **Commercial License**. For proprietary distribution, open an issue.
