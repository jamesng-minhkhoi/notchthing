import type React from "react";
import Link from "next/link";
import { ArrowRight } from "lucide-react";
import { AGENT_ONESHOT_PROMPT } from "@/lib/docs-data";
import { CopyButton } from "@/components/ui/CopyButton";
import { AgentPromptCopy } from "@/components/docs/AgentPromptCopy";
import { IndexPane, type IndexPaneItem } from "@/components/ui/IndexPane";
import { SceneCard } from "@/components/ui/SceneCard";

function SurfaceVisual() {
  return <div className="mt-auto flex items-end justify-center gap-7"><div className="flex flex-col items-center gap-2"><div className="h-5 w-24 rounded-b-[9px] bg-black" /><span className="font-mono-tabular text-[11px] text-[var(--muted)]">collapsed</span></div><div className="flex flex-col items-center gap-2"><div className="h-16 w-16 rounded-[14px] bg-black" /><span className="font-mono-tabular text-[11px] text-[var(--muted)]">card</span></div><div className="flex flex-col items-center gap-2"><div className="h-[70px] w-[120px] rounded-b-[18px] bg-black" /><span className="font-mono-tabular text-[11px] text-[var(--muted)]">expanded</span></div></div>;
}

const topics: IndexPaneItem[] = ([
  { id: "surfaces", label: "Three surfaces", body: <><p>A strip beside the camera, a 172pt card in the Overview, and the expanded view. Your plugin returns a layout for each.</p><SurfaceVisual /></> },
  { id: "data", label: "Data, not views", body: <><p>Build layouts from ui.* primitives. The host turns them into native SwiftUI.</p><pre>{`renderCollapsed(state) {\n  return {\n    left:  ui.icon("timer", { color: "amber" }),\n    right: ui.text("24:59", { mono: true })\n  }\n}`}</pre></> },
  { id: "budget", label: "A 250ms budget", body: <><p>Every call gets 250ms. Three exceptions or overruns in a row pause the plugin until it reloads.</p><div className="docs-budget"><strong>250</strong><span>ms per call</span></div></> },
  { id: "permissions", label: "Permissions, asked once", body: <><p>List what you need in manifest.json. The user approves it when installing.</p><pre>{`{ "id": "com.you.widget",\n  "permissions": ["mcp", "notifications"]\n}`}</pre></> },
  { id: "agents", label: "Agents can drive it", body: <><p>The Local MCP server on 127.0.0.1 gives coding agents tools from plugins that ask for mcp.</p><div className="docs-agent-diagram"><span>agent</span><code>127.0.0.1:41920</code><span>plugin</span></div></> },
] as Array<{ id: string; label: string; body: React.ReactNode }>).map(({ id, label, body }) => ({ id, label, content: <><h3>{label}</h3>{body}</>, touchContent: body }));

export function DocsOverview() {
  return <>
    <header className="docs-page-head">
      <h1>Build a notch plugin</h1>
      <p><strong>A plugin is three small files.</strong> NotchThing runs your JavaScript in a sandbox and draws it natively beside the camera.</p>
    </header>
    <SceneCard src="/scenes/violet.jpg" className="docs-command-scene">
      <div className="docs-command-pill"><span className="docs-command-prompt" aria-hidden="true">$</span><code>npx @notchthing/cli init my-widget</code><CopyButton value="npx @notchthing/cli init my-widget" className="docs-command-copy docs-copy-desktop" /><CopyButton value="npx @notchthing/cli init my-widget" iconOnly compact label="Copy command" className="docs-command-copy docs-copy-phone" /></div>
    </SceneCard>
    <p className="docs-command-caption">Then <code>npx @notchthing/cli dev ./my-widget --preview</code> opens it in a browser notch.</p>
    <section id="how-a-plugin-works" className="docs-overview-section"><h2>How a plugin works</h2><IndexPane items={topics} defaultId="surfaces" title="How a plugin works" indexWidth={220} paneHeight={250} className="docs-overview-index" /></section>
    <section id="using-an-agent" className="docs-agent-cta"><h2>Using an agent?</h2><p>Give it <Link href="/llms-full.txt">llms-full.txt</Link> (every page in one file) or <AgentPromptCopy value={AGENT_ONESHOT_PROMPT} label="copy the agent prompt" />.</p></section>
    <nav className="docs-next-row" aria-label="Next page"><Link className="docs-next-link" href="/docs/quickstart"><span>Next</span><strong>Quickstart <span className="m1-nudge"><ArrowRight size={13} aria-hidden="true" /></span></strong></Link></nav>
  </>;
}
