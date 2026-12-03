import type { Metadata } from "next";
import Link from "next/link";
import { ArrowLeft, ExternalLink } from "lucide-react";
import { CodeBlock } from "@/components/CodeBlock";

export const metadata: Metadata = {
  title: "Developer Docs",
  description:
    "Build native macOS notch plugins in TypeScript with @notchthing/sdk v2.1, preview in the browser simulator, test in CI, and publish to the open NotchThing registry.",
};

const NAV_ITEMS = [
  { id: "quickstart", label: "Quickstart & CLI" },
  { id: "manifest", label: "manifest.json" },
  { id: "primitives", label: "UI Primitives (v2.1)" },
  { id: "simulator-testing", label: "Simulator & Testing" },
  { id: "permissions", label: "Permissions & Events" },
  { id: "local-mcp", label: "Local MCP Bridge" },
  { id: "publish", label: "Publish to Registry" },
];

const CLI_QUICKSTART = `# Scaffold a new SDK v2.1 plugin with tests
npx @notchthing/cli init my-widget

# Validate manifest & live-preview in your browser (http://127.0.0.1:41925)
npx @notchthing/cli dev my-widget --preview`;

const QUICKSTART_CODE = `import { definePlugin, ui } from "@notchthing/sdk";

export default definePlugin({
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
    };
  },

  // Compact 172pt card shown inside the 4-column Overview tray
  renderCard(state) {
    return ui.vstack({ align: "center", spacing: 8 }, [
      ui.ring(state.remainingSec / 1500, {
        color: "amber",
        size: 64,
        label: \`\${Math.floor(state.remainingSec / 60)}m\`,
      }),
      ui.orb(state.running ? "pause.fill" : "play.fill", "toggle", {
        style: state.running ? "orb" : "orb_amber",
      }),
    ]);
  },

  // Full dedicated view when clicked in the Touch Bar strip
  renderExpanded(state) {
    return ui.hstack({ align: "center", spacing: 14 }, [
      ui.text(\`\${Math.floor(state.remainingSec / 60)}:00\`, {
        size: "hero",
        mono: true,
        color: "amber",
      }),
      ui.spacer(),
      ui.orb(state.running ? "pause.fill" : "play.fill", "toggle", {
        style: state.running ? "orb" : "orb_amber_solid",
      }),
    ]);
  },

  onAction(actionId, _payload, ctx) {
    if (actionId === "toggle") ctx.setState({ running: !ctx.state.running });
  },
});`;

const MANIFEST_CODE = `{
  "id": "com.yourname.my-plugin",
  "name": "My Notch Plugin",
  "shortName": "Plugin",
  "icon": "sparkles",
  "version": "1.0.0",
  "minHostVersion": "2.3.0",
  "author": "yourname",
  "repository": "https://github.com/yourname/notchthing-my-plugin",
  "description": "Short plain-English summary of what your plugin adds.",
  "entry": "plugin.js",
  "permissions": ["notifications", "processes", "mcp"],
  "dropTypes": ["drop:file"],
  "preferences": [
    {
      "key": "visualStyle",
      "title": "Icon Style",
      "type": "select",
      "options": ["Frosted Tiles", "Obsidian", "Swiss Hairline"],
      "defaultValue": "Frosted Tiles"
    }
  ]
}`;

const TESTING_CODE = `import assert from "node:assert/strict";
import { createTestPlugin } from "@notchthing/sdk/testing";
import myPlugin from "./plugin.js";

const harness = createTestPlugin(myPlugin, {
  preferences: { visualStyle: "Frosted Tiles" },
});

harness.triggerAction("toggle");
assert.equal(harness.state.running, true);

// Simulate macOS lid sleep or live process/usage feeds in CI
harness.emit("system:sleep");
const card = harness.renderCard();
assert.ok(card, "renders Overview card");`;

const MCP_CODE = `{
  "mcpServers": {
    "notchthing": {
      "url": "http://127.0.0.1:41920/mcp",
      "headers": {
        "Authorization": "Bearer nt_live_your_local_token"
      }
    }
  }
}`;

const MCP_CURL = `curl -X POST http://127.0.0.1:41920/mcp \\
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
        "message": "All 23 Swift tests passed",
        "progress": 1.0,
        "done": true
      }
    }
  }'`;

export default function DocsPage() {
  return (
    <div className="mx-auto max-w-[960px] px-6 py-14 sm:py-18">
      <Link
        href="/"
        className="mb-8 inline-flex items-center gap-1.5 text-[12.5px] font-medium text-[#737373] transition-colors hover:text-[#171717]"
      >
        <ArrowLeft className="h-3.5 w-3.5" />
        <span>Back to NotchThing</span>
      </Link>

      <div className="grid grid-cols-1 gap-12 md:grid-cols-12">
        {/* Sticky Left Sidebar */}
        <aside className="hidden md:col-span-3 md:block">
          <div className="sticky top-14 space-y-1">
            <p className="mb-3 px-2.5 text-[11px] font-medium text-[#a3a3a3]">
              SDK v2.1 · Host v2.3+
            </p>
            {NAV_ITEMS.map((item) => (
              <a
                key={item.id}
                href={`#${item.id}`}
                className="block rounded-[8px] px-2.5 py-1.5 text-[13px] font-normal text-[#737373] transition-colors hover:bg-black/[0.05] hover:text-[#171717]"
              >
                {item.label}
              </a>
            ))}
          </div>
        </aside>

        {/* Main Technical Content */}
        <div className="min-w-0 space-y-14 md:col-span-9">
          <header>
            <p className="text-[11.5px] font-medium text-[#a3a3a3]">NotchThing for Developers</p>
            <h1 className="mt-1.5 text-[28px] leading-[1.14] font-medium tracking-[-0.03em] text-[#171717] sm:text-[34px]">
              Build native MacBook notch plugins in TypeScript.
            </h1>
            <p className="mt-3 text-[14.5px] leading-[1.6] font-normal text-[#737373]">
              NotchThing executes plugins inside isolated macOS{" "}
              <code className="font-mono-tabular text-[13px] text-[#171717]">JavaScriptCore</code>{" "}
              VMs and renders your declarative UI tree with native SwiftUI primitives. Zero Xcode
              needed, 100% Apple Notarization-safe, and 0% CPU when disabled.
            </p>
          </header>

          {/* 1. Quickstart */}
          <section id="quickstart" className="scroll-mt-16 space-y-3.5">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              1. Quickstart (<code className="font-mono-tabular text-[16px]">@notchthing/sdk</code>)
            </h2>
            <p className="text-[14px] leading-[1.6] font-normal text-[#737373]">
              Scaffold a plugin with{" "}
              <code className="font-mono-tabular text-[#171717]">@notchthing/cli</code> and preview
              Collapsed, Overview Card, and Dedicated views live in your browser with{" "}
              <code className="font-mono-tabular text-[#171717]">--preview</code>.
            </p>
            <CodeBlock filename="terminal" code={CLI_QUICKSTART} />
            <p className="pt-1 text-[14px] leading-[1.6] font-normal text-[#737373]">
              A plugin is just <code className="font-mono-tabular text-[#171717]">manifest.json</code>{" "}
              and <code className="font-mono-tabular text-[#171717]">plugin.js</code>. Return
              declarative trees for{" "}
              <code className="font-mono-tabular text-[#171717]">renderCollapsed</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">renderCard</code>, and{" "}
              <code className="font-mono-tabular text-[#171717]">renderExpanded</code>.
            </p>
            <CodeBlock filename="plugin.ts" code={QUICKSTART_CODE} />
          </section>

          {/* 2. Manifest */}
          <section id="manifest" className="scroll-mt-16 space-y-3.5">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              2. Plugin Manifest
            </h2>
            <p className="text-[14px] leading-[1.6] font-normal text-[#737373]">
              Declare your plugin identity, capability permissions, optional{" "}
              <code className="font-mono-tabular text-[#171717]">preferences</code> (rendered
              automatically in NotchThing Settings), and Smart Drop Router types (
              <code className="font-mono-tabular text-[#171717]">drop:url</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">drop:audio</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">drop:file</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">drop:image</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">drop:text</code>).
            </p>
            <CodeBlock filename="manifest.json" code={MANIFEST_CODE} />
          </section>

          {/* 3. UI Primitives */}
          <section id="primitives" className="scroll-mt-16 space-y-3.5">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              3. Declarative UI Primitives (SDK v2.1)
            </h2>
            <div className="tactile-card overflow-x-auto rounded-[16px]">
              <table className="w-full min-w-[500px] text-left text-[13px]">
                <thead className="border-b border-black/[0.06] bg-black/[0.02] text-[11.5px] text-[#737373]">
                  <tr>
                    <th className="px-4 py-2.5 font-medium">Builder</th>
                    <th className="px-4 py-2.5 font-medium">Native SwiftUI Output</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-black/[0.05] text-[#737373]">
                  {[
                    ["ui.hstack / ui.vstack / ui.grid", "Native HStack, VStack & LazyVGrid — inherits macOS Sequoia Silk (0.52s + 2px blur) by default; optional motion: 'silk' | 'snappy' | 'none'"],
                    ["ui.scroll({ axis, maxHeight })", "Native horizontal or vertical ScrollView"],
                    ["ui.text(value, { size: 'hero' })", "SF Pro, tabular SF Mono, or StandBy rolling hero digits"],
                    ["ui.ring(0..1, { size, label })", "Circular OLED countdown/progress ring with centered metric"],
                    ["ui.ruler(0..1, { ticks })", "Precision 41-tick horizontal dial inspired by Apple Watch"],
                    ["ui.orb(sfSymbol, actionId)", "Tactile Watch-style circular action orb (orb / orb_amber)"],
                    ["ui.segmented(items)", "Compact 2-way capsule switch (e.g. Live | Usage)"],
                    ["ui.brand(name) / ui.status(kind)", "Crisp monochrome Retina brand marks & animated status glyphs"],
                    ["ui.badge(label, { pulse })", "Single-line status pill with optional live pulse dot"],
                    ["ui.progress / ui.slider / ui.toggle", "Capsule bar, interactive slider & native macOS switch"],
                    ["ui.input / ui.waveform / ui.dropzone", "Text input with onSubmit, 4-bar equalizer & drop target"],
                    ["ui.heatmap(cells, { rows, color, cellSize, cellLabels })", "Column-major activity heatmap & 7-day strip with hover date tooltips"],
                    ["ui.pager(count, activeIndex, { dotColors, actionId })", "Color-coded capsule page indicator with tap-to-jump"],
                    ["ui.fileTiles(files, { removeActionId, clearActionId })", "Native macOS drag-out file thumbnail shelf (NSItemProvider)"],
                    ["ui.mosaic(items, { columns, compact }) / ui.deck(items, idx)", "Visual-first 2×2 Mosaic & Stacked Deck with thumbnails, swatches, and drag-out"],
                    ["ui.hoverRow({ content, trailing, actions, tapActionId, detail })", "visionOS Fluid Float row with borderless hover surface, 3px blur-dissolve actions, optional tap, and unified inline detail accordion"],
                    ["onKeyDown(key, ctx)", "HUD keyboard handler ('space', 'enter', 'arrowLeft', 'arrowRight', 'delete')"],
                    ["ctx.clipboard.pasteToActiveApp(text)", "Write pasteboard and synthesize ⌘V when Accessibility is granted (requires 'clipboard')"],
                    ["ctx.files.{ open, quickLook, share }", "Native macOS Quick Look (QLPreviewPanel) & AirDrop/Share (requires 'files')"],
                    ["ctx.notes.{ list, create, open, delete }", "Two-way macOS Apple Notes sync (requires 'notes' permission)"],
                  ].map(([fn, desc]) => (
                    <tr key={fn}>
                      <td className="font-mono-tabular px-4 py-2.5 text-[12px] text-[#171717]">
                        {fn}
                      </td>
                      <td className="px-4 py-2.5 font-normal">{desc}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </section>

          {/* 4. Browser Simulator & Testing */}
          <section id="simulator-testing" className="scroll-mt-16 space-y-3.5">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              4. Browser Simulator &amp; Zero-macOS Unit Tests
            </h2>
            <p className="text-[14px] leading-[1.6] font-normal text-[#737373]">
              Run{" "}
              <code className="font-mono-tabular text-[#171717]">
                npx @notchthing/cli dev ./my-plugin --preview
              </code>{" "}
              to hot-reload your plugin in a browser notch simulator with clickable actions and mock
              event triggers (<code className="font-mono-tabular text-[#171717]">processes</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">usage</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">system:sleep</code>). For CI,
              import <code className="font-mono-tabular text-[#171717]">@notchthing/sdk/testing</code>:
            </p>
            <CodeBlock filename="test/plugin.test.mjs" code={TESTING_CODE} />
          </section>

          {/* 5. Permissions & Events */}
          <section id="permissions" className="scroll-mt-16 space-y-3">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              5. Sandbox Permissions &amp; System Events
            </h2>
            <p className="text-[14px] leading-[1.6] font-normal text-[#737373]">
              Every plugin runs in its own isolated{" "}
              <code className="font-mono-tabular text-[#171717]">JSVirtualMachine</code> with zero
              implicit OS access. Users explicitly approve declared capabilities (
              <code className="font-mono-tabular text-[#171717]">network</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">files</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">notifications</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">clipboard</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">notes</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">calendar</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">processes</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">mcp</code>) on install and can
              revoke any permission individually in Settings.
            </p>
            <p className="text-[14px] leading-[1.6] font-normal text-[#737373]">
              Subscribe to host events via{" "}
              <code className="font-mono-tabular text-[#171717]">onEvent(event, payload, ctx)</code>{" "}
              for <code className="font-mono-tabular text-[#171717]">processes</code> (running CLI
              processes), <code className="font-mono-tabular text-[#171717]">usage</code> (local AI
              account quota &amp; email),{" "}
              <code className="font-mono-tabular text-[#171717]">system:sleep</code>, and{" "}
              <code className="font-mono-tabular text-[#171717]">system:wake</code>.
            </p>
          </section>

          {/* 6. Local MCP */}
          <section id="local-mcp" className="scroll-mt-16 space-y-3.5">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              6. Local MCP Bridge (JSON-RPC 2.0)
            </h2>
            <p className="text-[14px] leading-[1.6] font-normal text-[#737373]">
              NotchThing ships a loopback-only JSON-RPC 2.0 MCP server on{" "}
              <code className="font-mono-tabular text-[#171717]">127.0.0.1:41920/mcp</code>{" "}
              protected by a per-Mac Bearer token (copyable in{" "}
              <strong>Settings → Local MCP</strong>). Connect Claude Code, Codex, Cursor, or any
              shell script to call <code className="font-mono-tabular text-[#171717]">update_status</code>{" "}
              or <code className="font-mono-tabular text-[#171717]">update_usage</code>:
            </p>
            <CodeBlock filename="mcp-config.json" code={MCP_CODE} />
            <CodeBlock filename="push-status.sh" code={MCP_CURL} />
          </section>

          {/* 7. Publish */}
          <section id="publish" className="scroll-mt-16 space-y-4">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              7. Publish to the Open Registry
            </h2>
            <p className="text-[14px] leading-[1.6] font-normal text-[#737373]">
              Tag a GitHub Release containing your{" "}
              <code className="font-mono-tabular text-[#171717]">manifest.json</code> and{" "}
              <code className="font-mono-tabular text-[#171717]">plugin.js</code>, then open a
              10-line Pull Request adding your plugin entry to{" "}
              <code className="font-mono-tabular text-[#171717]">registry.json</code>. Automated CI
              validates your schema and your plugin appears live inside NotchThing Settings and{" "}
              <Link href="/plugins" className="text-[#171717] underline underline-offset-4">
                /plugins
              </Link>
              .
            </p>

            <div className="flex flex-wrap gap-2.5 pt-1">
              <a
                href="https://github.com/jamesng-minhkhoi/notchthing-registry"
                target="_blank"
                rel="noopener noreferrer"
                className="tactile-cta inline-flex h-10 items-center gap-2 rounded-full px-5 text-[13px] font-medium"
              >
                <span>Open notchthing-registry</span>
                <ExternalLink className="h-3.5 w-3.5" />
              </a>
              <a
                href="https://github.com/jamesng-minhkhoi/notchthing/tree/main/plugins"
                target="_blank"
                rel="noopener noreferrer"
                className="tactile-ghost inline-flex h-10 items-center gap-2 rounded-full px-4.5 text-[13px] font-medium"
              >
                <span>View Reference Plugins</span>
                <ExternalLink className="h-3.5 w-3.5 text-[#737373]" />
              </a>
            </div>
          </section>
        </div>
      </div>
    </div>
  );
}
