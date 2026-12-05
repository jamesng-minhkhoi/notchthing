"use client";

import { useEffect, useRef, useState } from "react";
import { M1Label } from "@/components/ui/M1Label";

/** Inline, underlined text button inside a sentence: copies `value`, swaps to "Copied" for 1.6s. */
export function AgentPromptCopy({ value, label }: { value: string; label: string }) {
  const [copied, setCopied] = useState(false);
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);

  useEffect(() => () => {
    if (timer.current) clearTimeout(timer.current);
  }, []);

  const copy = async () => {
    try {
      await navigator.clipboard.writeText(value);
      setCopied(true);
      if (timer.current) clearTimeout(timer.current);
      timer.current = setTimeout(() => setCopied(false), 1600);
    } catch {
      // A rejected clipboard write leaves the label unchanged.
    }
  };

  return (
    <>
      <button type="button" className="docs-inline-copy" onClick={copy}>
        <M1Label labelKey={copied ? "copied" : "copy"}>{copied ? "Copied" : label}</M1Label>
      </button>
      <span className="sr-only" role="status">{copied ? "Agent prompt copied" : ""}</span>
    </>
  );
}
