export type SdkCategory =
  | "all"
  | "layout"
  | "display"
  | "interactive"
  | "data"
  | "context"
  | "manifest";

export interface SdkApiItem {
  category: Exclude<SdkCategory, "all">;
  signature: string;
  description: string;
  permission?: string;
  badge?: string;
  note?: string;
}

export const CLI_QUICKSTART = `# Scaffold a classic-script plugin with manifest.json, plugin.js, and node:test suite
npx @notchthing/cli init my-widget

# Validate manifest & live-preview in your browser (http://127.0.0.1:41925)
npx @notchthing/cli dev ./my-widget --preview`;

export const QUICKSTART_CLASSIC = `// plugin.js — Classic ES2022 script evaluated by macOS JavaScriptCore (no import/export)
definePlugin({
  initialState: { remainingSec: 1500, running: false },

  renderCollapsed(state) {
    if (!state.running) return null;
    return {
      left: ui.icon("timer", { color: "amber", size: 13 }),
      right: ui.text(\`\${Math.floor(state.remainingSec / 60)}:00\`, {
        size: "xs",
        mono: true,
        color: "amber",
      }),
      priority: 70,
      accentColor: "amber",
    };
  },

  // Compact 172pt card inside the 4-column Overview tray
  renderCard(state, ctx) {
    const label = String(ctx.preferences.label || "Focus");
    return ui.vstack({ align: "center", spacing: 8 }, [
      ui.ring(state.remainingSec / 1500, {
        color: "amber",
        size: 64,
        label: \`\${Math.floor(state.remainingSec / 60)}m\`,
      }),
      ui.text(label, { size: "xs", color: "muted" }),
      ui.orb({
        icon: state.running ? "pause.fill" : "play.fill",
        variant: state.running ? "neutral" : "amber",
        actionId: "toggle",
      }),
    ]);
  },

  // Dedicated expanded view when selected in the Touch Bar strip
  renderExpanded(state) {
    return ui.hstack({ align: "center", spacing: 14 }, [
      ui.text(\`\${Math.floor(state.remainingSec / 60)}:00\`, {
        size: "hero",
        mono: true,
        color: "amber",
      }),
      ui.spacer(),
      ui.orb({
        icon: state.running ? "pause.fill" : "play.fill",
        variant: state.running ? "neutral" : "amber_solid",
        actionId: "toggle",
      }),
    ]);
  },

  onAction(actionId, _payload, ctx) {
    if (actionId === "toggle") ctx.setState({ running: !ctx.state.running });
  },
});`;

export const QUICKSTART_TS_BUNDLE = `// src/plugin.ts — Author with @notchthing/sdk TypeScript types, then bundle to classic IIFE
import { definePlugin, ui } from "@notchthing/sdk";

export default definePlugin({
  initialState: { count: 0 },
  renderCollapsed: (s) => (s.count > 0 ? { right: ui.text(String(s.count), { mono: true }) } : null),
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

// Bundle without ESM import/export statements for JavaScriptCore:
// npx esbuild src/plugin.ts --bundle --format=iife --target=es2022 --outfile=plugin.js`;

export const MANIFEST_CODE = `{
  "id": "com.yourname.my-plugin",
  "name": "My Notch Plugin",
  "shortName": "Plugin",
  "icon": "sparkles",
  "version": "1.0.0",
  "minHostVersion": "2.4.0",
  "author": "yourname",
  "repository": "https://github.com/yourname/notchthing-my-plugin",
  "description": "Short plain-English summary of what your plugin adds.",
  "entry": "plugin.js",
  "permissions": ["notifications", "processes", "mcp"],
  "allowedDomains": ["api.example.com"],
  "processMatch": ["claude", "codex", "cursor"],
  "dropTypes": ["drop:file", "drop:text"],
  "collapsed": {
    "supportsLeftSlot": true,
    "supportsRightSlot": true,
    "defaultPriority": 70
  },
  "commands": [
    {
      "id": "focus_plugin",
      "title": "Open My Plugin",
      "defaultShortcut": "option+command+p"
    }
  ],
  "preferences": [
    {
      "key": "visualStyle",
      "title": "Icon Style",
      "type": "select",
      "options": ["frosted", "obsidian", "hairline"],
      "optionLabels": {
        "frosted": "Frosted Tiles",
        "obsidian": "Obsidian",
        "hairline": "Swiss Hairline"
      },
      "defaultValue": "frosted"
    },
    {
      "key": "apiToken",
      "title": "API Token",
      "description": "Stored securely in macOS Keychain",
      "type": "secret"
    }
  ]
}`;

export const TESTING_CODE = `import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import vm from "node:vm";
import { ui } from "@notchthing/sdk";
import { createTestPlugin } from "@notchthing/sdk/testing";

function loadClassicPlugin() {
  let def;
  const code = fs.readFileSync(new URL("../plugin.js", import.meta.url), "utf8");
  vm.runInNewContext(code, { definePlugin: (d) => { def = d; return d; }, ui, console });
  return def;
}

test("toggles state, handles shortcuts, and responds to host events", () => {
  const harness = createTestPlugin(loadClassicPlugin(), {
    preferences: { label: "Deep Work" },
    initialStorage: { count: 2 },
  });

  harness.mount();
  harness.action("toggle");
  assert.equal(harness.state.running, true);

  // Simulate macOS lid sleep, HUD open, and keyboard shortcuts in CI
  harness.event("system:sleep");
  harness.event("hud:open");
  harness.keyDown("space");

  const card = harness.renderCard();
  assert.ok(card, "renders Overview card");
});`;

export const MCP_CODE = `{
  "mcpServers": {
    "notchthing": {
      "url": "http://127.0.0.1:41920/mcp",
      "headers": {
        "Authorization": "Bearer nt_live_your_local_token"
      }
    }
  }
}`;

export const MCP_CURL = `# Supported JSON-RPC methods: initialize, tools/list, tools/call (64KB max body)
curl -X POST http://127.0.0.1:41920/mcp \\
  -H "Authorization: Bearer nt_live_your_local_token" \\
  -H "Content-Type: application/json" \\
  -d '{
    "jsonrpc": "2.0",
    "id": 1,
    "method": "tools/call",
    "params": {
      "name": "update_status",
      "arguments": {
        "agent": "Claude Code",
        "message": "All 39 Swift tests passed",
        "progress": 1.0,
        "done": true
      }
    }
  }'`;

export const PUBLISH_CODE = `# 1. Package manifest.json + plugin.js into a release .zip (max 1 directory deep)
zip -r my-plugin-1.0.0.zip manifest.json plugin.js

# 2. Compute the mandatory 64-char SHA-256 checksum
shasum -a 256 my-plugin-1.0.0.zip

# 3. Upload the .zip to a GitHub Release and add downloadUrl + sha256 to registry.json`;

export const AGENT_ONESHOT_PROMPT = `Read https://notchthing.vercel.app/llms-full.txt and https://notchthing.vercel.app/schemas/manifest.schema.json.
Build a NotchThing plugin in a new folder using \`npx @notchthing/cli init my-plugin\`.
Rules:
1. Keep plugin.js as classic ES2022 calling global \`definePlugin({ ... })\` (no ESM import/export) or bundle TS with \`esbuild --format=iife\`.
2. Use \`ui.orb({ icon, variant, actionId })\` (single options object) and \`ui.spacer(0)\` instead of null/false inside \`children[]\`.
3. Test with \`@notchthing/sdk/testing\` (\`harness.action()\`, \`harness.event()\`, \`harness.keyDown()\`) and verify with \`npx @notchthing/cli validate\`.`;

export const RUNTIME_INVARIANTS = [
  {
    title: "Classic ES2022 script only (no ESM)",
    detail:
      "NotchThing executes plugin.js with JSContext.evaluateScript and the CLI simulator uses vm.runInNewContext. Never leave raw import/export statements in plugin.js; call global definePlugin({...}) or bundle TypeScript with esbuild --format=iife.",
  },
  {
    title: "250ms budget & 3-error circuit breaker",
    detail:
      "Every JS call (onMount, onTick, renderCard, renderExpanded, onAction) is budgeted to 250ms. Three consecutive exceptions or budget overruns fault and pause the plugin until reloaded.",
  },
  {
    title: "No null/false inside children[]",
    detail:
      "NotchNodeRenderer decodes children as non-optional [NotchNode]. Use ui.spacer(0) or filter falsy items out before returning stacks/grids.",
  },
  {
    title: "172pt Overview card & native input quirks",
    detail:
      "renderCard() renders inside a hard-clipped 172pt card (4 cards/page). ui.input submitActionId passes undefined payload on macOS (.onSubmit reads ctx.state.draft); ui.progress is display-only (use ui.slider for scrubbing).",
  },
] as const;

export const SDK_API_ITEMS: SdkApiItem[] = [
  {
    category: "layout",
    signature: "ui.hstack(opts, children) / ui.vstack(opts, children)",
    description:
      "Native HStack / VStack with spacing, align ('leading' | 'center' | 'trailing'), padding, and optional motion ('silk' | 'snappy' | 'none'). Inherits macOS Sequoia Silk (0.52s + 2px blur) by default.",
    badge: "v2.4.4",
  },
  {
    category: "layout",
    signature: "ui.grid({ columns, spacing }, children)",
    description: "Multi-column grid rendered via nested VStack + HStack rows (safe in borderless NSHostingView).",
  },
  {
    category: "layout",
    signature: "ui.scroll({ axis, maxHeight }, children)",
    description: "Horizontal or vertical native ScrollView capped to maxHeight.",
  },
  {
    category: "layout",
    signature: "ui.spacer(minLength?)",
    description: "Flexible SwiftUI Spacer(). Pass ui.spacer(0) as a safe no-op placeholder instead of null.",
  },
  {
    category: "display",
    signature: "ui.text(value, { size, weight, color, mono, lines })",
    description: "Sizes: xs (11pt), sm (12.5pt), md (14pt), lg (18pt), xl (26pt), hero (44pt). mono: true enables tabular rolling digits.",
  },
  {
    category: "display",
    signature: "ui.icon(sfSymbol, { color, size, tiled? })",
    description: "SF Symbol glyph. Set tiled: true to frame inside a tinted squircle icon tile.",
  },
  {
    category: "display",
    signature: "ui.brand(name, { tiled?, color, size })",
    description: "Vector marks: 'antigravity' | 'claude' | 'codex' | 'cursor' | 'opencode' | 'pi' | 'generic'.",
    badge: "v2.4.4",
  },
  {
    category: "display",
    signature: "ui.status(kind, { size })",
    description: "Animated status glyphs: 'orbit' | 'dots' | 'sonar' | 'check' | 'check_muted'.",
  },
  {
    category: "display",
    signature: "ui.badge(label, { color, pulse }) / ui.waveform(active, color)",
    description: "Single-line status pill with optional pulse dot, and 4-bar Apple Green equalizer.",
  },
  {
    category: "display",
    signature: "ui.ring(0..1, { size, label, color }) / ui.ruler(0..1, { ticks })",
    description: "Circular OLED countdown ring and Watch-style horizontal dial (ticks clamped 12..61).",
  },
  {
    category: "display",
    signature: "ui.image(src, { size, radius }) / ui.progress(0..1, { color })",
    description: "Rounded AsyncImage thumbnail and display-only capsule progress bar (use ui.slider for scrubbing).",
  },
  {
    category: "interactive",
    signature: "ui.orb({ icon, label, variant, actionId, payload })",
    description: "Single options object. Variants: 'neutral' | 'amber' | 'amber_solid'.",
  },
  {
    category: "interactive",
    signature: "ui.button({ label, icon, style, color, size, active, disabled, menuItems, a11yLabel })",
    description: "13 styles: primary, ghost, subtle, destructive, check, orb, orb_amber, orb_amber_solid, text_active, text_muted, icon_halo (spins arrow.clockwise / bursts checkmark), chip, chip_active; optional menuItems renders a native macOS dropdown Menu.",
    badge: "v2.4.4",
  },
  {
    category: "interactive",
    signature: "ui.segmented([{ label, actionId, active }])",
    description: "Compact 2-way capsule switch (e.g. Live | Usage or Shelf | Clipboard).",
  },
  {
    category: "interactive",
    signature: "ui.slider / ui.toggle / ui.input / ui.dropzone",
    description: "Interactive slider, native macOS switch, text input (onSubmit reads ctx.state.draft), and drop target visual.",
  },
  {
    category: "data",
    signature: "ui.hoverRow({ content, trailing, actions, tapActionId, tapPayload, detail, contextMenu })",
    description: "Borderless visionOS Fluid Float row with 3px blur-dissolve hover actions, optional tap highlight (when interactive), inline detail accordion, and right-click contextMenu.",
    badge: "v2.4.4",
  },
  {
    category: "data",
    signature: "ui.heatmap(cells, { rows, color, cellSize, spacing, todayIndex, cellLabels })",
    description: "Column-major activity grid (auto-fits 26-week columns when >=14 cols; negative values render invisible future slots) with diagonal bloom & hover tooltips.",
    badge: "v2.4.3",
  },
  {
    category: "data",
    signature: "ui.pager(count, activeIndex, { dotColors, actionId })",
    description: "Pill-elongating dot pager with per-dot tint and tap-to-jump.",
    badge: "v2.4.3",
  },
  {
    category: "data",
    signature: "ui.mosaic(items, opts) / ui.deck(items, activeIndex, opts)",
    description: "Visual-first 2×2 Mosaic (4 compact / 6 expanded items) and Stacked Deck with thumbnails, pins, and native drag-out.",
    badge: "v2.4.1",
  },
  {
    category: "data",
    signature: "ui.fileTiles(files, { removeActionId, clearActionId })",
    description: "Native macOS NSItemProvider drag-out file thumbnail shelf.",
    badge: "v2.4.0",
  },
  {
    category: "context",
    signature: "ctx.storage.{ get, set, delete } & ctx.preferences",
    description: "Per-plugin JSON persistence in Application Support/NotchThing/PluginData/<id>.json + user preferences ('secret' prefs stored in macOS Keychain).",
  },
  {
    category: "context",
    signature: "ctx.notes.{ list, create, open, delete }",
    description: "Async two-way Apple Notes bridge via osascript (list clamped 1..20; returns needsPermission: true on macOS -1743).",
    permission: "notes",
    badge: "v2.4.1",
  },
  {
    category: "context",
    signature: "ctx.files.{ open, quickLook, share }",
    description: "Open in Finder, native Quick Look (QLPreviewPanel), and AirDrop/macOS Share sheet.",
    permission: "files",
    badge: "v2.4.1",
  },
  {
    category: "context",
    signature: "ctx.clipboard.{ readText, writeText, pasteToActiveApp }",
    description: "Read/write pasteboard text. pasteToActiveApp(text) synthesizes ⌘V and also requires macOS Accessibility (AXIsProcessTrusted).",
    permission: "clipboard",
    badge: "v2.4.1",
  },
  {
    category: "context",
    signature: "ctx.fetch(url, { method, headers, body }) & ctx.openURL(url)",
    description: "Async HTTP fetch (8s timeout, returns { ok, status, body } string; enforces manifest.allowedDomains) & http/https openURL.",
    permission: "network",
  },
  {
    category: "context",
    signature: "ctx.notify(title, body) & ctx.log(message)",
    description: "Displays an in-HUD toast banner and streams logs to the 80-entry buffer in Settings → Advanced.",
  },
  {
    category: "context",
    signature: "onEvent(name, payload, ctx) & onKeyDown(key, ctx)",
    description: "Events: 'processes' (3s diffed), 'usage' (120s diffed), 'hud:open', 'clipboard:change' (1.2s), 'system:sleep', 'system:wake'. Keys: 'space', 'enter', 'arrowLeft', 'arrowRight', 'delete' (⌘⌫).",
    badge: "v2.4.1",
  },
  {
    category: "manifest",
    signature: "manifest.processMatch[] & pref 'watchedProcesses'",
    description: "Required for 'processes' events to fire; word-boundary regex filtering out OS/Chrome/Electron helper daemons.",
    permission: "processes",
  },
  {
    category: "manifest",
    signature: "manifest.commands[] & action 'command:<id>'",
    description: "Declares global/local keyboard shortcuts (e.g. 'option+command+n') that open the plugin tab and invoke onAction('command:<id>').",
  },
  {
    category: "manifest",
    signature: "manifest.mcpTools[] & onMCP(toolName, args, ctx)",
    description: "Registers tools on Local MCP (127.0.0.1:41920/mcp). Supports initialize, tools/list, and tools/call.",
    permission: "mcp",
  },
];

export const PERMISSION_MATRIX = [
  { permission: "network", apis: "ctx.fetch(url, opts), ctx.openURL(url)", scope: "Requires manifest.allowedDomains[] for fetch; http/https only for openURL" },
  { permission: "files", apis: "ctx.files.open / quickLook / share", scope: "Finder reveal, QLPreviewPanel, and NSSharingServicePicker" },
  { permission: "clipboard", apis: "ctx.clipboard.*, event 'clipboard:change'", scope: "pasteToActiveApp() also requires macOS Accessibility trust" },
  { permission: "notes", apis: "ctx.notes.list / create / open / delete", scope: "Two-way Notes.app Apple Events sync (triggers macOS Automation prompt)" },
  { permission: "processes", apis: "events 'processes' & 'usage'", scope: "Requires manifest.processMatch[] or watchedProcesses preference" },
  { permission: "mcp", apis: "manifest.mcpTools[], onMCP(tool, args, ctx)", scope: "Exposes tools on loopback 127.0.0.1:41920/mcp (token in Settings → Advanced)" },
  { permission: "notifications", apis: "ctx.notify(title, body)", scope: "Renders in-HUD toast banners (note: 'calendar' is reserved/unimplemented)" },
] as const;

export function buildLlmsTxt(): string {
  return `# NotchThing

> Apple-notarized macOS 14.2+ notch host with isolated JavaScriptCore plugins, declarative SwiftUI primitives, and a loopback JSON-RPC 2.0 Local MCP bridge.

## Canonical Developer & Machine-Readable Docs
- Full Developer Specification (Markdown): https://notchthing.vercel.app/llms-full.txt
- Docs Page (Markdown): https://notchthing.vercel.app/docs.md
- Interactive Developer Docs: https://notchthing.vercel.app/docs
- Plugin Manifest JSON Schema: https://notchthing.vercel.app/schemas/manifest.schema.json
- NotchNode UI JSON Schema: https://notchthing.vercel.app/schemas/notch-node.schema.json

## Product & Distribution
- Live Plugin Registry: https://notchthing.vercel.app/plugins
- Download Page: https://notchthing.vercel.app/download
- Direct Latest .dmg Redirect: https://notchthing.vercel.app/download/latest
- Changelog: https://notchthing.vercel.app/changelog
- GitHub Repository: https://github.com/jamesng-minhkhoi/notchthing
- Plugin Registry Repository: https://github.com/jamesng-minhkhoi/notchthing-registry
`;
}

export function buildLlmsFullMarkdown(): string {
  const apiLines = SDK_API_ITEMS.map(
    (item) =>
      `- \`${item.signature}\` — ${item.description}${item.permission ? ` *(permission: \`${item.permission}\`)*` : ""}`,
  ).join("\n");

  const permLines = PERMISSION_MATRIX.map(
    (p) => `- \`${p.permission}\`: ${p.apis} — ${p.scope}`,
  ).join("\n");

  const invariantLines = RUNTIME_INVARIANTS.map(
    (inv) => `- **${inv.title}**: ${inv.detail}`,
  ).join("\n");

  return `# NotchThing Developer Documentation (SDK v2.1 · Host v2.4.4)

NotchThing executes plugins inside isolated macOS \`JavaScriptCore\` (\`JSVirtualMachine\`) sandboxes and renders declarative \`NotchNode\` JSON trees with native SwiftUI views.

## Critical Runtime Invariants (Read Before Generating Code)
${invariantLines}

## 1. Quickstart & CLI
\`\`\`bash
${CLI_QUICKSTART}
\`\`\`

### Zero-Build Classic \`plugin.js\` (Works Directly in NotchThing & Simulator)
\`\`\`js
${QUICKSTART_CLASSIC}
\`\`\`

### TypeScript + \`esbuild\` Bundle
\`\`\`ts
${QUICKSTART_TS_BUNDLE}
\`\`\`

## 2. \`manifest.json\` Schema (https://notchthing.vercel.app/schemas/manifest.schema.json)
Required fields enforced by host \`PluginManifest\`: \`id\`, \`name\`, \`shortName\`, \`icon\`, \`version\`, \`minHostVersion\`, \`author\`, \`repository\`, \`description\`, \`entry\`, \`permissions\`.
Use \`"minHostVersion": "2.4.0"\` when using \`ui.mosaic\`, \`ui.deck\`, \`ui.hoverRow\`, \`ctx.notes\`, \`ctx.files\`, \`ctx.clipboard.pasteToActiveApp\`, or \`onKeyDown\`.

\`\`\`json
${MANIFEST_CODE}
\`\`\`

## 3. Declarative UI Primitives, Context APIs & Host Events
Schema: https://notchthing.vercel.app/schemas/notch-node.schema.json

${apiLines}

## 4. Permission Matrix
${permLines}

## 5. Zero-macOS Unit Testing (\`@notchthing/sdk/testing\`)
\`createTestPlugin\` exposes \`mount()\`, \`unmount()\`, \`expand()\`, \`tick()\`, \`action(id, payload)\`, \`keyDown(key)\`, \`event(name, payload)\`, \`drop(payload)\`, \`mcp(toolName, args)\`, \`renderCollapsed()\`, \`renderCard()\`, and \`renderExpanded()\`.

\`\`\`js
${TESTING_CODE}
\`\`\`

## 6. Local MCP Bridge (\`127.0.0.1:41920/mcp\`)
Enabled by default on loopback \`127.0.0.1:41920/mcp\`. Copy your Bearer token from **Settings → Advanced**.
- Supported JSON-RPC 2.0 methods: \`initialize\` (protocol \`2024-11-05\`), \`tools/list\` (returns \`{ name, description, pluginId }\`), \`tools/call\` (accepts \`params.name\`, optional \`params.pluginId\`, and \`params.arguments\`).
- Max HTTP body: 64KB.

\`\`\`json
${MCP_CODE}
\`\`\`

\`\`\`bash
${MCP_CURL}
\`\`\`

## 7. Publishing Anywhere or to the Open Registry
Direct & deep-link installs supported without gatekeeping:
- \`notchthing://install?repo=owner/repo\` or \`https://notchthing.vercel.app/plugins?repo=owner/repo\`
- \`notchthing://install?url=https://.../plugin.zip\`
- \`notchthing://registry/add?url=https://.../registry.json\`
- Or drop any local \`.zip\` / folder in Settings → Plugins → + Install (inspect \`plugin.js\` before enabling).

\`\`\`bash
${PUBLISH_CODE}
\`\`\`
`;
}
