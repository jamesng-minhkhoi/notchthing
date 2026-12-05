"use client";

import { useEffect, useRef, useState } from "react";
import { AnimatePresence, motion, useReducedMotion } from "motion/react";
import { CodeBlock } from "@/components/CodeBlock";
import { QUICKSTART_CLASSIC, QUICKSTART_TS_BUNDLE } from "@/lib/docs-data";

const SWAP = [0.45, 0, 0.55, 1] as const;
const EASE = [0.22, 1, 0.36, 1] as const;
const tabs = [
  { id: "classic", label: "Classic plugin.js" },
  { id: "ts", label: "TypeScript + esbuild" },
] as const;

/** Tabs sliding (16) as one shared highlight (M20, 300ms); code cross-fades with old and new overlapping (M16) while the frame resizes (card-resize 01). */
export function QuickstartCodeTabs() {
  const [mode, setMode] = useState<"classic" | "ts">("classic");
  const reduce = useReducedMotion();
  const inner = useRef<HTMLDivElement>(null);
  const [height, setHeight] = useState<number | "auto">("auto");

  useEffect(() => {
    const node = inner.current;
    if (!node) return;
    const observer = new ResizeObserver(() => setHeight(node.offsetHeight));
    observer.observe(node);
    return () => observer.disconnect();
  }, []);

  return <div className="space-y-3">
    <div className="flex flex-wrap items-center gap-2" role="tablist" aria-label="Quickstart language">
      {tabs.map((tab) => (
        <button key={tab.id} type="button" role="tab" aria-selected={mode === tab.id} onClick={() => setMode(tab.id)} className={`docs-code-tab relative ${mode === tab.id ? "active" : ""}`}>
          {mode === tab.id && <motion.span layoutId="quickstart-tab" aria-hidden="true" className="absolute inset-0 rounded-full bg-[var(--raised)]" transition={reduce ? { duration: 0 } : { duration: 0.3, ease: SWAP }} />}
          <span className="relative">{tab.label}</span>
        </button>
      ))}
      <span className="text-xs text-[var(--muted)]">{mode === "classic" ? "Runs directly in JavaScriptCore & CLI simulator" : "Compile to classic IIFE before dropping into DevPlugins/"}</span>
    </div>
    <motion.div className="overflow-hidden" initial={false} animate={{ height }} transition={reduce ? { duration: 0 } : { duration: 0.3, ease: EASE }}>
      <div ref={inner} className="relative">
        <AnimatePresence mode="popLayout" initial={false}>
          <motion.div
            key={mode}
            initial={reduce ? { opacity: 0 } : { opacity: 0, y: 4, filter: "blur(2px)" }}
            animate={{ opacity: 1, y: 0, filter: "blur(0px)" }}
            exit={{ opacity: 0, transition: { duration: 0.12 } }}
            transition={{ duration: 0.15, ease: EASE }}
          >
            <CodeBlock filename={mode === "classic" ? "plugin.js" : "src/plugin.ts"} code={mode === "classic" ? QUICKSTART_CLASSIC : QUICKSTART_TS_BUNDLE} />
          </motion.div>
        </AnimatePresence>
      </div>
    </motion.div>
  </div>;
}
