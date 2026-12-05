"use client";

import { useState } from "react";
import { CodeBlock } from "@/components/CodeBlock";
import { QUICKSTART_CLASSIC, QUICKSTART_TS_BUNDLE } from "@/lib/docs-data";

export function QuickstartCodeTabs() {
  const [mode, setMode] = useState<"classic" | "ts">("classic");
  return <div className="space-y-3">
    <div className="flex flex-wrap items-center gap-2" role="tablist" aria-label="Quickstart language">
      <button type="button" role="tab" aria-selected={mode === "classic"} onClick={() => setMode("classic")} className={`docs-code-tab ${mode === "classic" ? "active" : ""}`}>Classic plugin.js</button>
      <button type="button" role="tab" aria-selected={mode === "ts"} onClick={() => setMode("ts")} className={`docs-code-tab ${mode === "ts" ? "active" : ""}`}>TypeScript + esbuild</button>
      <span className="text-xs text-[var(--muted)]">{mode === "classic" ? "Runs directly in JavaScriptCore & CLI simulator" : "Compile to classic IIFE before dropping into DevPlugins/"}</span>
    </div>
    <CodeBlock filename={mode === "classic" ? "plugin.js" : "src/plugin.ts"} code={mode === "classic" ? QUICKSTART_CLASSIC : QUICKSTART_TS_BUNDLE} />
  </div>;
}
