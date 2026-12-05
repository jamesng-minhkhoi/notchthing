"use client";

import { useEffect, useRef, useState } from "react";
import { Check, Copy } from "lucide-react";
import { Pill } from "./Pill";
import { M1Label } from "./M1Label";

export function CopyButton({
  value,
  iconOnly = false,
  className = "",
  label = "Copy",
}: {
  value: string;
  iconOnly?: boolean;
  className?: string;
  label?: string;
}) {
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
      // A rejected clipboard write leaves the button in its current state.
    }
  };

  return (
    <Pill
      variant="soft"
      onClick={copy}
      aria-label={iconOnly ? (copied ? "Copied" : label) : undefined}
      className={`min-h-9 px-3 text-[13px] ${className}`}
    >
      {copied ? <Check aria-hidden="true" size={14} /> : <Copy aria-hidden="true" size={14} />}
      {!iconOnly && <M1Label labelKey={copied ? "copied" : "copy"}>{copied ? "Copied" : label}</M1Label>}
    </Pill>
  );
}
