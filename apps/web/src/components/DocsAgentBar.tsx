"use client";

import { useState } from "react";
import { Bot, Check, Copy, FileCode2, FileText, Sparkles } from "lucide-react";
import {
  AGENT_ONESHOT_PROMPT,
  QUICKSTART_CLASSIC,
  QUICKSTART_TS_BUNDLE,
} from "@/lib/docs-data";
import { CodeBlock } from "./CodeBlock";

export function DocsAgentBar({ fullMarkdown }: { fullMarkdown: string }) {
  const [copiedMode, setCopiedMode] = useState<"md" | "prompt" | null>(null);

  const copyText = (text: string, mode: "md" | "prompt") => {
    void navigator.clipboard.writeText(text);
    setCopiedMode(mode);
    setTimeout(() => setCopiedMode(null), 1600);
  };

  return (
    <div className="tactile-card rounded-[16px] p-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center gap-2.5">
          <span className="tactile-inset inline-flex h-8 w-8 items-center justify-center rounded-[9px] text-[#171717]">
            <Bot className="h-4 w-4" strokeWidth={1.75} />
          </span>
          <div>
            <div className="text-[12.5px] font-medium text-[#171717]">
              Agent-Ready Docs &amp; Schemas
            </div>
            <div className="text-[11.5px] text-[#737373]">
              Feed exact SDK v2.1 + Host v2.4.4 contracts to Claude Code, Codex, Cursor, or Antigravity.
            </div>
          </div>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <button
            type="button"
            onClick={() => copyText(fullMarkdown, "md")}
            className="tactile-cta inline-flex h-8 items-center gap-1.5 rounded-full px-3.5 text-[12px] font-medium"
          >
            {copiedMode === "md" ? (
              <>
                <Check className="h-3.5 w-3.5 text-[#30d158]" />
                <span>Copied Markdown</span>
              </>
            ) : (
              <>
                <Copy className="h-3.5 w-3.5" />
                <span>Copy Full Docs (.md)</span>
              </>
            )}
          </button>

          <button
            type="button"
            onClick={() => copyText(AGENT_ONESHOT_PROMPT, "prompt")}
            className="tactile-ghost inline-flex h-8 items-center gap-1.5 rounded-full px-3.5 text-[12px] font-medium"
          >
            {copiedMode === "prompt" ? (
              <>
                <Check className="h-3.5 w-3.5 text-[#1c8a38]" />
                <span>Prompt Copied</span>
              </>
            ) : (
              <>
                <Sparkles className="h-3.5 w-3.5 text-[#737373]" />
                <span>Copy Agent Prompt</span>
              </>
            )}
          </button>
        </div>
      </div>

      <div className="mt-3 flex flex-wrap items-center gap-2 border-t border-black/[0.06] pt-3 text-[11.5px] text-[#737373]">
        <span className="font-medium text-[#171717]">Machine endpoints:</span>
        {[
          ["/llms.txt", "llms.txt", FileText],
          ["/llms-full.txt", "llms-full.txt", FileText],
          ["/docs.md", "docs.md", FileText],
          ["/schemas/manifest.schema.json", "manifest.schema.json", FileCode2],
          ["/schemas/notch-node.schema.json", "notch-node.schema.json", FileCode2],
        ].map(([href, label, Icon]) => {
          const Comp = Icon as typeof FileText;
          return (
            <a
              key={String(href)}
              href={String(href)}
              target="_blank"
              rel="noopener noreferrer"
              className="font-mono-tabular inline-flex items-center gap-1 rounded-full bg-black/[0.04] px-2.5 py-1 text-[11px] text-[#171717] transition-colors hover:bg-black/[0.08]"
            >
              <Comp className="h-3 w-3 text-[#737373]" />
              <span>{String(label)}</span>
            </a>
          );
        })}
      </div>
    </div>
  );
}

export function QuickstartCodeTabs() {
  const [mode, setMode] = useState<"classic" | "ts">("classic");

  return (
    <div className="space-y-2.5">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <div className="inline-flex rounded-full bg-black/[0.05] p-0.5 text-[12px]">
          <button
            type="button"
            onClick={() => setMode("classic")}
            className={`rounded-full px-3 py-1 font-medium transition-colors ${
              mode === "classic"
                ? "bg-white text-[#171717] shadow-xs"
                : "text-[#737373] hover:text-[#171717]"
            }`}
          >
            Classic plugin.js (Zero Build)
          </button>
          <button
            type="button"
            onClick={() => setMode("ts")}
            className={`rounded-full px-3 py-1 font-medium transition-colors ${
              mode === "ts"
                ? "bg-white text-[#171717] shadow-xs"
                : "text-[#737373] hover:text-[#171717]"
            }`}
          >
            TypeScript + esbuild
          </button>
        </div>
        <span className="text-[11.5px] text-[#737373]">
          {mode === "classic"
            ? "Runs directly in JavaScriptCore & CLI simulator"
            : "Compile to classic IIFE before dropping into DevPlugins/"}
        </span>
      </div>

      <CodeBlock
        filename={mode === "classic" ? "plugin.js" : "src/plugin.ts"}
        code={mode === "classic" ? QUICKSTART_CLASSIC : QUICKSTART_TS_BUNDLE}
      />
    </div>
  );
}
