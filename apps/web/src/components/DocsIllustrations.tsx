"use client";

import { useState } from "react";
import { ArrowRight, Check, ChevronRight, Lock, Pause, Play, RefreshCw, ShieldCheck, Sparkles, Terminal } from "lucide-react";

/** Visualizes how one plugin renders across Collapsed Ears, Overview Card (172pt), and Expanded HUD. */
export function NotchSurfacesDiagram() {
  return (
    <figure className="rounded-[20px] bg-[#050507] p-5 text-[#ededef] shadow-[0_16px_40px_rgba(0,0,0,0.16)] ring-1 ring-white/[0.08]">
      <div className="flex flex-wrap items-center justify-between gap-2 text-[11.5px] text-[#a1a1aa]">
        <span className="font-medium text-white">Three Native Notch Surfaces</span>
        <span className="font-mono-tabular text-[#30d158]">
          1 Plugin → Collapsed · 172pt Card · 410pt Expanded
        </span>
      </div>

      <div className="mt-4 grid gap-3 sm:grid-cols-3">
        {/* 1. Collapsed */}
        <div className="rounded-[14px] border border-white/[0.08] bg-[#0c0c0e] p-3.5">
          <div className="font-mono-tabular text-[11px] font-medium text-[#ff9f0a]">
            1. renderCollapsed(s, ctx)
          </div>
          <div className="mt-3 flex items-center justify-between rounded-full border border-white/10 bg-black px-3 py-1.5">
            <span className="inline-flex items-center gap-1.5 text-[11px] text-[#ff9f0a]">
              <span className="h-2 w-2 rounded-full bg-[#ff9f0a]" />
              <span>Focus</span>
            </span>
            <span className="rounded bg-white/[0.06] px-1.5 py-0.5 text-[9.5px] text-[#71717a]">
              112pt Cam
            </span>
            <span className="font-mono-tabular text-[11px] text-[#ff9f0a]">24:59</span>
          </div>
          <p className="mt-3 text-[11.5px] leading-[1.5] text-[#a1a1aa]">
            Left &amp; right bezel ears, <code className="text-white">priority</code> tie-break, and{" "}
            <code className="text-white">accentColor</code> glow.
          </p>
        </div>

        {/* 2. Overview Card */}
        <div className="rounded-[14px] border border-white/[0.08] bg-[#0c0c0e] p-3.5">
          <div className="font-mono-tabular text-[11px] font-medium text-[#30d158]">
            2. renderCard(s, ctx)
          </div>
          <div className="mt-3 flex flex-col items-center justify-center rounded-[12px] border border-white/[0.07] bg-[#141418] py-3">
            <div className="relative flex h-11 w-11 items-center justify-center rounded-full border-[3px] border-[#ff9f0a]/25">
              <div className="absolute inset-0 rounded-full border-[3px] border-transparent border-t-[#ff9f0a] border-r-[#ff9f0a]" />
              <span className="font-mono-tabular text-[11px] font-semibold text-white">25m</span>
            </div>
            <span className="mt-1.5 text-[10px] text-[#8e8e93]">172pt hard-clipped card</span>
          </div>
          <p className="mt-3 text-[11.5px] leading-[1.5] text-[#a1a1aa]">
            4-column Overview tray (<code className="text-white">142pt+</code> wide,{" "}
            <code className="text-white">172pt</code> tall).
          </p>
        </div>

        {/* 3. Dedicated Expanded */}
        <div className="rounded-[14px] border border-white/[0.08] bg-[#0c0c0e] p-3.5">
          <div className="font-mono-tabular text-[11px] font-medium text-[#0a84ff]">
            3. renderExpanded(s, ctx)
          </div>
          <div className="mt-3 flex items-center justify-between rounded-[12px] border border-white/[0.07] bg-[#141418] px-3 py-3.5">
            <div>
              <div className="text-[9.5px] text-[#8e8e93]">Deep Work</div>
              <div className="font-mono-tabular text-[18px] leading-tight font-semibold text-[#ff9f0a]">
                25:00
              </div>
            </div>
            <span className="inline-flex h-8 w-8 items-center justify-center rounded-full bg-[#ff9f0a] text-black">
              <Play className="h-3.5 w-3.5 fill-current" />
            </span>
          </div>
          <p className="mt-3 text-[11.5px] leading-[1.5] text-[#a1a1aa]">
            <code className="text-white">410pt</code> full tab (<code className="text-white">330pt</code>{" "}
            max height) + <code className="text-white">onKeyDown</code>.
          </p>
        </div>
      </div>
    </figure>
  );
}

/** OLED specimen gallery showing visual output of key NotchNode primitives, including interactive hoverRow. */
export function PrimitiveSpecimenGrid() {
  const [hoveredRow, setHoveredRow] = useState(false);
  const [expandedDetail, setExpandedDetail] = useState(false);

  const heatLevels = [0, 1, 3, 2, 0, 2, 4, 1, 2, 4, 3, 2, 1, 0, 2, 3, 4, 2, 1, 3, 4];

  return (
    <div className="grid gap-3 sm:grid-cols-2">
      {/* Specimen 1: Gauges & Heatmap */}
      <div className="rounded-[16px] bg-[#050507] p-4 text-[#ededef] ring-1 ring-white/[0.08]">
        <div className="flex items-center justify-between text-[11px] text-[#8e8e93]">
          <span className="font-mono-tabular text-white">ui.ring · ui.ruler · ui.heatmap</span>
          <span>OLED Gauges</span>
        </div>
        <div className="mt-3 flex items-center gap-4">
          <div className="relative flex h-12 w-12 shrink-0 items-center justify-center rounded-full border-[3.5px] border-[#30d158]/20">
            <div className="absolute inset-0 rounded-full border-[3.5px] border-transparent border-t-[#30d158] border-r-[#30d158] border-b-[#30d158]" />
            <span className="font-mono-tabular text-[11px] font-semibold">78%</span>
          </div>

          <div className="min-w-0 flex-1 space-y-2">
            {/* Ruler ticks */}
            <div className="flex items-end justify-between gap-[2px] px-0.5">
              {Array.from({ length: 19 }).map((_, idx) => (
                <span
                  key={idx}
                  className={`w-[1.5px] rounded-full ${
                    idx === 12
                      ? "h-4 bg-white shadow-[0_0_6px_rgba(255,255,255,0.85)]"
                      : idx % 4 === 0
                        ? "h-2.5 bg-white/45"
                        : "h-1.5 bg-white/20"
                  }`}
                />
              ))}
            </div>
            {/* Heatmap cells */}
            <div className="grid grid-cols-7 gap-1">
              {heatLevels.map((lvl, i) => (
                <span
                  key={i}
                  className="h-2.5 rounded-[2.5px]"
                  style={{
                    backgroundColor:
                      lvl === 0
                        ? "rgba(255,255,255,0.08)"
                        : lvl === 1
                          ? "rgba(48,209,88,0.28)"
                          : lvl === 2
                            ? "rgba(48,209,88,0.52)"
                            : lvl === 3
                              ? "rgba(48,209,88,0.78)"
                              : "#30d158",
                  }}
                />
              ))}
            </div>
          </div>
        </div>
      </div>

      {/* Specimen 2: Interactive ui.hoverRow */}
      <div className="rounded-[16px] bg-[#050507] p-4 text-[#ededef] ring-1 ring-white/[0.08]">
        <div className="flex items-center justify-between text-[11px] text-[#8e8e93]">
          <span className="font-mono-tabular text-white">ui.hoverRow (v2.4.4)</span>
          <button
            type="button"
            onClick={() => setExpandedDetail((v) => !v)}
            className="text-[10.5px] text-[#30d158] underline-offset-2 hover:underline"
          >
            {expandedDetail ? "Hide detail" : "Click row to toggle detail"}
          </button>
        </div>

        <div
          onMouseEnter={() => setHoveredRow(true)}
          onMouseLeave={() => setHoveredRow(false)}
          onClick={() => setExpandedDetail((v) => !v)}
          className={`mt-3 cursor-pointer rounded-[11px] px-3 py-2.5 transition-all duration-300 ${
            hoveredRow || expandedDetail ? "bg-white/[0.07]" : "bg-transparent"
          }`}
        >
          <div className="flex items-center justify-between gap-2">
            <div className="flex min-w-0 items-center gap-2">
              <span className="h-2 w-2 shrink-0 rounded-full bg-[#30d158]" />
              <span className="truncate text-[12.5px] font-medium text-white">Claude Code</span>
              <span className="font-mono-tabular text-[10.5px] text-[#8e8e93]">PID 4821</span>
            </div>

            {hoveredRow ? (
              <div className="flex items-center gap-1.5">
                <span className="rounded-full bg-white/10 px-2 py-0.5 text-[10px] text-white">
                  Activity
                </span>
                <ChevronRight
                  className={`h-3.5 w-3.5 text-[#a1a1aa] transition-transform ${
                    expandedDetail ? "rotate-90" : ""
                  }`}
                />
              </div>
            ) : (
              <span className="font-mono-tabular text-[11px] text-[#8e8e93]">2m ago</span>
            )}
          </div>

          {expandedDetail && (
            <div className="mt-2 border-t border-white/[0.08] pt-2 text-[11px] text-[#a1a1aa]">
              Inline <code className="text-white">detail</code> accordion · Branch <code className="text-white">main</code> · Hover to swap trailing → actions.
            </div>
          )}
        </div>
      </div>

      {/* Specimen 3: Brands & Status Glyphs */}
      <div className="rounded-[16px] bg-[#050507] p-4 text-[#ededef] ring-1 ring-white/[0.08]">
        <div className="flex items-center justify-between text-[11px] text-[#8e8e93]">
          <span className="font-mono-tabular text-white">ui.brand · ui.status</span>
          <span>7 Brands · 5 Statuses</span>
        </div>
        <div className="mt-3 flex flex-wrap gap-1.5">
          {["antigravity", "claude", "codex", "cursor", "opencode", "pi", "generic"].map((b) => (
            <span
              key={b}
              className="font-mono-tabular rounded-[7px] border border-white/10 bg-white/[0.05] px-2 py-1 text-[10.5px] text-[#e4e4e7]"
            >
              {b}
            </span>
          ))}
        </div>
        <div className="mt-2.5 flex flex-wrap items-center gap-2 text-[10.5px] text-[#8e8e93]">
          <span className="inline-flex items-center gap-1 text-[#30d158]">
            <RefreshCw className="h-3 w-3" /> orbit
          </span>
          <span>· dots · sonar ·</span>
          <span className="inline-flex items-center gap-1 text-[#30d158]">
            <Check className="h-3 w-3" /> check
          </span>
          <span>· check_muted</span>
        </div>
      </div>

      {/* Specimen 4: Buttons & Kinetic States */}
      <div className="rounded-[16px] bg-[#050507] p-4 text-[#ededef] ring-1 ring-white/[0.08]">
        <div className="flex items-center justify-between text-[11px] text-[#8e8e93]">
          <span className="font-mono-tabular text-white">ui.button · ui.orb · ui.segmented</span>
          <span>13 Styles</span>
        </div>
        <div className="mt-3 flex flex-wrap items-center gap-2">
          <span className="rounded-full bg-white px-2.5 py-1 text-[11px] font-medium text-black">
            primary
          </span>
          <span className="rounded-full bg-white/10 px-2.5 py-1 text-[11px] text-white/85">
            subtle
          </span>
          <span className="rounded-full bg-[#30d158]/15 px-2.5 py-1 text-[11px] text-[#30d158]">
            chip_active
          </span>
          <span className="rounded-full bg-[#ff453a]/15 px-2.5 py-1 text-[11px] text-[#ff453a]">
            destructive
          </span>
          <span className="inline-flex h-6 w-6 items-center justify-center rounded-full bg-[#ff9f0a] text-black">
            <Pause className="h-3 w-3 fill-current" />
          </span>
        </div>
      </div>
    </div>
  );
}

/** Illustrates isolated JavaScriptCore execution, 250ms budget, permissions, and Drop routing. */
export function SandboxRuntimeDiagram() {
  const steps = [
    {
      title: "1. plugin.js",
      sub: "Classic ES2022 script",
      detail: "definePlugin({ ... })",
    },
    {
      title: "2. JSVirtualMachine",
      sub: "250ms budget · 3-err breaker",
      detail: "Isolated per-plugin sandbox",
    },
    {
      title: "3. Permission Gate",
      sub: "Keychain secret + user grants",
      detail: "ctx.fetch / notes / files",
    },
    {
      title: "4. NotchNodeRenderer",
      sub: "Native SwiftUI VStack/HStack",
      detail: "0% CPU when disabled",
    },
  ];

  return (
    <figure className="tactile-card rounded-[16px] p-4 sm:p-5">
      <div className="flex items-center justify-between text-[11.5px] text-[#737373]">
        <span className="inline-flex items-center gap-1.5 font-medium text-[#171717]">
          <ShieldCheck className="h-3.5 w-3.5 text-[#1c8a38]" />
          <span>Execution &amp; Sandbox Pipeline</span>
        </span>
        <span className="font-mono-tabular">No Xcode · Apple Notarization-safe</span>
      </div>

      <div className="mt-3.5 grid gap-2 sm:grid-cols-4">
        {steps.map((step, i) => (
          <div key={step.title} className="relative rounded-[12px] border border-black/[0.07] bg-white p-3">
            <div className="text-[12px] font-semibold text-[#171717]">{step.title}</div>
            <div className="mt-0.5 text-[11px] text-[#1c8a38]">{step.sub}</div>
            <div className="font-mono-tabular mt-1.5 text-[10.5px] text-[#737373]">{step.detail}</div>
            {i < steps.length - 1 && (
              <ArrowRight className="mt-1 hidden h-3 w-3 text-[#a3a3a3] sm:absolute sm:top-1/2 sm:-right-2 sm:block sm:-translate-y-1/2" />
            )}
          </div>
        ))}
      </div>

      <div className="mt-3 flex flex-wrap items-center gap-2 rounded-[10px] bg-black/[0.03] px-3 py-2 text-[11.5px] text-[#737373]">
        <span className="font-medium text-[#171717]">Smart Drop Router:</span>
        <span>Dropped item</span>
        <ArrowRight className="h-3 w-3" />
        <span>Music Stash (URL/Audio)</span>
        <ArrowRight className="h-3 w-3" />
        <span>First enabled plugin matching <code className="font-mono-tabular text-[#171717]">manifest.dropTypes[]</code></span>
        <ArrowRight className="h-3 w-3" />
        <code className="font-mono-tabular text-[#171717]">onDrop(payload, ctx)</code>
      </div>
    </figure>
  );
}

/** Illustrates loopback MCP HTTP JSON-RPC 2.0 flow between coding agents and NotchThing. */
export function LocalMcpDiagram() {
  return (
    <figure className="tactile-card rounded-[16px] p-4 sm:p-5">
      <div className="flex flex-wrap items-center justify-between gap-2 text-[11.5px] text-[#737373]">
        <span className="inline-flex items-center gap-1.5 font-medium text-[#171717]">
          <Terminal className="h-3.5 w-3.5" />
          <span>Loopback MCP Flow (127.0.0.1:41920/mcp)</span>
        </span>
        <span className="inline-flex items-center gap-1 text-[#1c8a38]">
          <Lock className="h-3 w-3" />
          <span>Bearer nt_live_... (Settings → Advanced)</span>
        </span>
      </div>

      <div className="mt-3.5 grid gap-2 sm:grid-cols-3">
        <div className="rounded-[12px] border border-black/[0.07] bg-white p-3">
          <div className="text-[12px] font-semibold text-[#171717]">Agent / CLI Client</div>
          <p className="mt-1 text-[11.5px] leading-[1.45] text-[#737373]">
            Claude Code, Codex, Cursor, or <code className="font-mono-tabular text-[#171717]">curl</code>{" "}
            sends <code className="font-mono-tabular text-[#171717]">POST</code> (&le;64KB).
          </p>
        </div>

        <div className="rounded-[12px] border border-black/[0.07] bg-white p-3">
          <div className="text-[12px] font-semibold text-[#171717]">LocalMCPServer</div>
          <p className="mt-1 text-[11.5px] leading-[1.45] text-[#737373]">
            Verifies Bearer token, routes <code className="font-mono-tabular text-[#171717]">initialize</code>,{" "}
            <code className="font-mono-tabular text-[#171717]">tools/list</code>,{" "}
            <code className="font-mono-tabular text-[#171717]">tools/call</code>.
          </p>
        </div>

        <div className="rounded-[12px] border border-black/[0.07] bg-white p-3">
          <div className="inline-flex items-center gap-1 text-[12px] font-semibold text-[#171717]">
            <Sparkles className="h-3 w-3 text-[#ff9f0a]" />
            <span>Plugin onMCP(tool, args)</span>
          </div>
          <p className="mt-1 text-[11.5px] leading-[1.45] text-[#737373]">
            Updates notch state, collapsed ear badge, and optional in-HUD toast.
          </p>
        </div>
      </div>
    </figure>
  );
}
