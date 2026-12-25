# NotchThing Plugin Standard — v2.0 Specification

This document defines the open standard for building, packaging, signing, and distributing **NotchThing** plugins (SDK v2.0, SOLID capability architecture).

---

## 1. Plugin Package Structure

Every distributed plugin is a lightweight folder (or GitHub Release asset) containing **only two required files**:

```text
my-plugin/
├── manifest.json   # Static metadata, declared capabilities, drop types & preferences
└── plugin.js       # Single bundled ES2022 file compiled from TypeScript via @notchthing/sdk
```

Zero native `.dylib` or `.bundle` binaries are loaded — guaranteeing **100% macOS Hardened Runtime & Apple Notarization compatibility** and instant sandboxing.

---

## 2. `manifest.json` Schema

```json
{
  "$schema": "https://notchthing.dev/schemas/manifest-v1.json",
  "id": "com.notchthing.focus-timer",
  "name": "Focus Timer",
  "shortName": "Focus",
  "icon": "timer",
  "version": "1.0.0",
  "minHostVersion": "2.0.0",
  "author": "notchthing",
  "repository": "https://github.com/jamesng-minhkhoi/notchthing-plugin-focus",
  "description": "Pomodoro countdown beside the closed notch with ambient chimes.",
  "entry": "plugin.js",
  "permissions": [
    "notifications",
    "mcp"
  ],
  "dropTypes": [],
  "collapsed": {
    "supportsLeftSlot": true,
    "supportsRightSlot": true,
    "defaultPriority": 70
  },
  "mcpTools": [
    {
      "name": "start_timer",
      "description": "Start a focus countdown in the MacBook notch",
      "inputSchema": {
        "type": "object",
        "properties": {
          "minutes": { "type": "number" },
          "label": { "type": "string" }
        },
        "required": ["minutes"]
      }
    }
  ],
  "preferences": [
    {
      "key": "defaultMinutes",
      "title": "Default Session Length",
      "type": "number",
      "default": 25
    }
  ]
}
```

### Capability Permissions (`permissions[]`)
| Permission | Grants Access To |
|---|---|
| `network` | Sandboxed `fetch()` (optionally scoped to `allowedDomains[]`) |
| `notifications` | Native macOS `UNUserNotificationCenter` alerts & notch toasts |
| `files` | Temporary file stash inside plugin's sandboxed Application Support container |
| `clipboard` | Read/write macOS pasteboard on explicit user action |
| `calendar` | Read-only EventKit upcoming events (triggers native macOS prompt) |
| `mcp` | Receive tool calls & live progress pushes via NotchThing Local MCP Bridge |

### Drop Router Types (`dropTypes[]`)
- `drop:url` (optionally filtered by `urlPatterns`, e.g., `youtube.com`, `spotify.com`)
- `drop:audio` (`.mp3`, `.m4a`, `.wav`, `.flac`, `.aiff`)
- `drop:file` (any Finder file URL)
- `drop:image` (`.png`, `.jpg`, `.webp`, `.heic`)
- `drop:text` (plain string drops)

---

## 3. Declarative UI Primitive Tree (`NotchNode`)

Plugins never render HTML/DOM. Instead, `renderCollapsed()` and `renderExpanded()` return a lightweight JSON `NotchNode` tree mapped 1:1 to NotchThing's native SwiftUI primitives:

| Node Type | Props | SwiftUI Mapping |
|---|---|---|
| `hstack` / `vstack` | `spacing`, `align`, `padding`, `children` | `HStack` / `VStack` |
| `spacer` | `minLength` | `Spacer` |
| `text` | `value`, `size` (`xs`/`sm`/`md`/`lg`/`xl`), `weight`, `color`, `mono`, `lines` | `Text` (SF Pro / SF Mono tabular) |
| `icon` | `sfSymbol`, `color`, `size` | `Image(systemName:)` |
| `image` | `src` (local/cached URL), `size`, `radius` | `NotchArtworkTile` |
| `badge` | `label`, `color`, `pulse` | Status dot / capsule badge |
| `progress` | `value` (`0..1`), `color`, `interactive`, `onSeek` | Native scrubber / progress bar |
| `waveform` | `active`, `color` (default `#30D158`) | 4-bar Apple System Green equalizer |
| `button` | `label`, `icon`, `style` (`primary`/`ghost`/`subtle`), `actionId`, `payload` | Native `MagnetiteButtonStyle` |
| `list` | `items[]`, `reorderable`, `onSelect`, `onReorder` | `SpotlightReorderList` |
| `dropzone` | `label`, `accepts[]` | Dashed hardware drop well |
| `grid` | `columns`, `spacing`, `children` | `LazyVGrid` (flexible columns) |
| `scroll` | `axis` (`vertical`/`horizontal`), `maxHeight`, `children` | `ScrollView` |
| `slider` | `value`, `min`, `max`, `step`, `color`, `actionId` | Native SwiftUI `Slider` (dispatches numeric payload) |
| `toggle` | `label`, `value`, `actionId` | Native macOS `Toggle` switch (dispatches boolean payload) |
| `input` | `placeholder`, `value`, `actionId`, `submitLabel` | Native dark `TextField` (dispatches string payload on submit) |

### SDK v2.0 Context Capabilities & Lifecycle Hooks
- **Persistent Storage (`ctx.storage`):** Sandboxed per-plugin key-value store (`get`, `set`, `remove`, `keys`) persisted to `~/Library/Application Support/NotchThing/PluginStorage/<plugin-id>.json`.
- **User Preferences (`ctx.preferences`):** Typed read access to `manifest.json` `preferences[]` defaults and user overrides.
- **Capabilities (`PluginCapabilityProvider`):**
  - `ctx.clipboard.read()` / `ctx.clipboard.write(text)` (requires `clipboard` permission)
  - `ctx.openURL(url)` (opens `https://` / `http://` URLs via macOS `NSWorkspace`)
  - `ctx.fetch(url, { method })` (requires `network` permission; optionally scoped to `manifest.allowedDomains[]`)
  - `console.log` / `console.warn` / `console.error` / `ctx.log` → streams directly to **Settings → Local MCP → Plugin Developer Console**
- **Lifecycle Hooks (ISP traits):** `onMount(ctx)`, `onUnmount(ctx)`, `onExpand(expanded, ctx)`, `onTick(ctx)`, `onAction(actionId, payload, ctx)`, `onDrop(items, ctx)`, `onMCP(toolName, args, ctx)`.

### Developer CLI (`@notchthing/cli`)
- `notchthing init <name>` — Scaffolds a ready-to-run TypeScript/JS plugin (`manifest.json` + `plugin.js`).
- `notchthing validate [dir]` — Validates manifest schema, permissions, preferences, and entry bundle before submission.
- `notchthing dev [dir]` — Watches the plugin directory and syncs live to `~/Library/Application Support/NotchThing/DevPlugins/`, triggering zero-polling `DispatchSourceFileSystemObject` hot-reload in NotchThing.

---

## 4. TypeScript SDK (`@notchthing/sdk`) Authoring Example

```ts
import { definePlugin, ui } from "@notchthing/sdk";

export default definePlugin({
  initialState: { remainingSec: 1500, running: false, label: "Deep Work" },

  renderCollapsed(state) {
    if (!state.running) return null;
    return {
      left: ui.icon("timer", { color: "amber" }),
      right: ui.text(formatMMSS(state.remainingSec), { mono: true, color: "amber" }),
      priority: 70,
      live: true, // takes the place of the music bars while it runs
    };
  },

  renderExpanded(state) {
    return ui.hstack({ align: "center", spacing: 12 }, [
      ui.vstack({ spacing: 2 }, [
        ui.text(state.label, { size: "xs", color: "amber" }),
        ui.text(formatMMSS(state.remainingSec), { size: "xl", mono: true }),
      ]),
      ui.spacer(),
      ui.button({ label: "+5m", style: "subtle", actionId: "add_5m" }),
      ui.button({
        label: state.running ? "Pause" : "Start",
        style: "primary",
        actionId: "toggle",
      }),
    ]);
  },

  onAction(actionId, _payload, ctx) {
    if (actionId === "toggle") ctx.setState({ running: !ctx.state.running });
    if (actionId === "add_5m") ctx.setState({ remainingSec: ctx.state.remainingSec + 300 });
  },

  onMCP(toolName, args, ctx) {
    if (toolName === "start_timer") {
      ctx.setState({
        remainingSec: Math.round(Number(args.minutes) * 60),
        label: String(args.label ?? "Focus"),
        running: true,
      });
      return { ok: true };
    }
  },
});
```

---

## 5. Open Registry Schema (`jamesng-minhkhoi/notchthing-registry`)

`registry.json` hosted at the root of `jamesng-minhkhoi/notchthing-registry`. Official `com.notchthing.*` entries ship inside the app and omit `downloadUrl`/`sha256`; a community entry looks like this:

```json
{
  "schemaVersion": 1,
  "updatedAt": "2026-12-06T00:00:00.000Z",
  "plugins": [
    {
      "id": "com.your-name.my-widget",
      "name": "My Widget",
      "shortName": "Widget",
      "author": "your-github-handle",
      "official": false,
      "description": "One sentence on what it shows in the notch.",
      "repo": "your-github-handle/my-widget",
      "latestVersion": "1.0.0",
      "minHostVersion": "2.4.0",
      "permissions": ["network"],
      "dropTypes": [],
      "downloadUrl": "https://github.com/your-github-handle/my-widget/releases/download/v1.0.0/my-widget-1.0.0.zip",
      "sha256": "<64 lowercase hex characters>"
    }
  ]
}
```

`scripts/validate.mjs` in the registry repo enforces this in CI (known `permissions`/`dropTypes`, reverse-DNS `id`, reserved `com.notchthing.*` namespace, https `.zip`, 64-hex `sha256`).

---

## 6. Local MCP & HTTP/IPC Bridge

NotchThing Core exposes a local-only bridge (disabled by default until enabled in **Settings → Local MCP**):
- **stdio MCP binary** (`notchthing-mcp` inside `NotchThing.app/Contents/MacOS/`) so Claude Code, Codex, and Cursor connect with a 3-line MCP config.
- **Localhost HTTP/Unix Socket** (`~/.notchthing/mcp.sock` or `http://127.0.0.1:41920` with per-install bearer token) so shell scripts and CI hooks can push live notch updates:
  ```bash
  notchthing notify --plugin agent-monitor --progress 0.72 --text "Running Swift tests..."
  ```
