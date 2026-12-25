export type SdkCategory =
  | "all"
  | "layout"
  | "display"
  | "interactive"
  | "data"
  | "context"
  | "manifest";

export type { SdkApiItem } from "./sdk-api";
export { SDK_API_ITEMS } from "./sdk-api";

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
      live: true, // shows instead of the music bars while it runs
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
  {
    title: "Color tokens carry meaning, never the only signal",
    detail:
      "People can restyle their notch: light cards, colored cards, photos, or a single ink. The host picks a readable shade for each token (green = good, amber = careful, red = trouble), and gauges use the style's accent. In a one-ink style every token looks the same, so pair color with a word, number or icon. Check all four with the Style switch in the --preview simulator.",
  },
] as const;

export const PERMISSION_MATRIX = [
  { permission: "network", apis: "ctx.fetch(url, opts), ctx.openURL(url)", scope: "Requires manifest.allowedDomains[] for fetch; http/https only for openURL" },
  { permission: "files", apis: "ctx.files.open / quickLook / share", scope: "Finder reveal, QLPreviewPanel, and NSSharingServicePicker" },
  { permission: "clipboard", apis: "ctx.clipboard.*, event 'clipboard:change'", scope: "pasteToActiveApp() also requires macOS Accessibility trust" },
  { permission: "notes", apis: "ctx.notes.list / create / open / delete", scope: "Two-way Notes.app Apple Events sync (triggers macOS Automation prompt)" },
  { permission: "processes", apis: "events 'processes' & 'usage'", scope: "Requires manifest.processMatch[] or watchedProcesses preference" },
  { permission: "telemetry", apis: "event 'telemetry' (2s live snapshot)", scope: "CPU, GPU, RAM, network, disk, battery/watts, thermal & read-only fan RPM" },
  { permission: "mcp", apis: "manifest.mcpTools[], onMCP(tool, args, ctx)", scope: "Exposes tools on loopback 127.0.0.1:41920/mcp (token in Settings → Advanced)" },
  { permission: "notifications", apis: "ctx.notify(title, body)", scope: "Renders in-HUD toast banners (note: 'calendar' is reserved/unimplemented)" },
] as const;
