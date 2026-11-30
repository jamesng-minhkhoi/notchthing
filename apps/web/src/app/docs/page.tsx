import type { Metadata } from "next";
import Link from "next/link";
import { ArrowLeft, ExternalLink } from "lucide-react";
import { CodeBlock } from "@/components/CodeBlock";

export const metadata: Metadata = {
  title: "Developer Docs",
  description:
    "Build native macOS notch plugins in TypeScript with @notchthing/sdk, connect via Local MCP, and publish to the open NotchThing registry.",
};

const NAV_ITEMS = [
  { id: "quickstart", label: "Quickstart" },
  { id: "manifest", label: "manifest.json" },
  { id: "primitives", label: "UI Primitives" },
  { id: "permissions", label: "Permissions" },
  { id: "local-mcp", label: "Local MCP Bridge" },
  { id: "publish", label: "Publish to Registry" },
];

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

  renderExpanded(state) {
    return ui.hstack({ align: "center", spacing: 12 }, [
      ui.text("Deep Work", { size: "sm", color: "amber", weight: "medium" }),
      ui.spacer(),
      ui.button({
        label: state.running ? "Pause" : "Start",
        style: "primary",
        actionId: "toggle",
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
  "minHostVersion": "2.0.0",
  "author": "yourname",
  "repository": "https://github.com/yourname/notchthing-my-plugin",
  "description": "Short plain-English summary of what your plugin adds.",
  "entry": "plugin.js",
  "permissions": ["notifications", "mcp"],
  "dropTypes": ["drop:file"]
}`;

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
        "message": "All 15 Swift tests passed",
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
              Plugin Standard v1.0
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
        <div className="space-y-14 md:col-span-9">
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
              A NotchThing plugin is just two files: <code className="font-mono-tabular text-[#171717]">manifest.json</code> and{" "}
              <code className="font-mono-tabular text-[#171717]">plugin.js</code>. Call{" "}
              <code className="font-mono-tabular text-[#171717]">definePlugin(...)</code> and return
              declarative UI trees for the collapsed bezel and expanded HUD.
            </p>
            <CodeBlock filename="plugin.ts" code={QUICKSTART_CODE} />
          </section>

          {/* 2. Manifest */}
          <section id="manifest" className="scroll-mt-16 space-y-3.5">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              2. Plugin Manifest
            </h2>
            <p className="text-[14px] leading-[1.6] font-normal text-[#737373]">
              Declare your plugin identity, required capabilities, and optional Smart Drop Router
              types (<code className="font-mono-tabular text-[#171717]">drop:url</code>,{" "}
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
              3. Declarative UI Primitives
            </h2>
            <div className="tactile-card overflow-hidden rounded-[16px]">
              <table className="w-full text-left text-[13px]">
                <thead className="border-b border-black/[0.06] bg-black/[0.02] text-[11.5px] text-[#737373]">
                  <tr>
                    <th className="px-4 py-2.5 font-medium">Builder</th>
                    <th className="px-4 py-2.5 font-medium">Native SwiftUI Output</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-black/[0.05] text-[#737373]">
                  {[
                    ["ui.hstack / ui.vstack / ui.grid", "Native HStack, VStack & LazyVGrid layouts"],
                    ["ui.scroll({ axis, maxHeight })", "Native horizontal or vertical ScrollView"],
                    ["ui.text(value, opts)", "SF Pro or tabular SF Mono text with color tokens"],
                    ["ui.icon(sfSymbol)", "Native macOS SF Symbol image"],
                    ["ui.badge(label, opts)", "Status pill with optional live pulse dot"],
                    ["ui.progress(0..1) / ui.slider", "Capsule progress bar & interactive value slider"],
                    ["ui.toggle / ui.input", "Native macOS switch & text input with onSubmit"],
                    ["ui.waveform(active)", "4-bar Apple System Green (#30D158) equalizer"],
                    ["ui.button({ actionId })", "Native Magnetite capsule button triggering onAction()"],
                    ["ui.dropzone(label)", "Hardware-styled dashed drop target"],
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

          {/* 4. Permissions */}
          <section id="permissions" className="scroll-mt-16 space-y-3">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              4. Sandbox &amp; Capability Permissions
            </h2>
            <p className="text-[14px] leading-[1.6] font-normal text-[#737373]">
              Every plugin runs in its own isolated{" "}
              <code className="font-mono-tabular text-[#171717]">JSVirtualMachine</code> with zero
              implicit OS access. Users explicitly approve declared capabilities (
              <code className="font-mono-tabular text-[#171717]">network</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">files</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">notifications</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">clipboard</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">calendar</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">mcp</code>) on install and can
              revoke any permission individually in Settings.
            </p>
          </section>

          {/* 5. Local MCP */}
          <section id="local-mcp" className="scroll-mt-16 space-y-3.5">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              5. Local MCP Bridge (JSON-RPC 2.0)
            </h2>
            <p className="text-[14px] leading-[1.6] font-normal text-[#737373]">
              NotchThing ships a loopback-only JSON-RPC 2.0 MCP server on{" "}
              <code className="font-mono-tabular text-[#171717]">127.0.0.1:41920/mcp</code>{" "}
              protected by a per-Mac Bearer token (copyable in{" "}
              <strong>Settings → Local MCP</strong>). Connect Claude Code, Codex, Cursor, or any
              shell script:
            </p>
            <CodeBlock filename="mcp-config.json" code={MCP_CODE} />
            <CodeBlock filename="push-status.sh" code={MCP_CURL} />
          </section>

          {/* 6. Publish */}
          <section id="publish" className="scroll-mt-16 space-y-4">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              6. Publish to the Open Registry
            </h2>
            <p className="text-[14px] leading-[1.6] font-normal text-[#737373]">
              Tag a GitHub Release containing your <code className="font-mono-tabular text-[#171717]">manifest.json</code> and{" "}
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
