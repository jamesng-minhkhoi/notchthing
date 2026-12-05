"use client";

import { useEffect, useRef, useState } from "react";
import { Copy } from "lucide-react";
import { Pill } from "./Pill";
import { M1Label } from "./M1Label";
import { CheckGlyph } from "./Pending";

export function CopyButton({
  value,
  iconOnly = false,
  className = "",
  label = "Copy",
  compact = false,
}: {
  value: string;
  iconOnly?: boolean;
  className?: string;
  label?: string;
  /** Keep the icon-only width when copied (a check, no word), for tight rows. */
  compact?: boolean;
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

  // Copied: accent tint, check + "Copied". An icon-only button grows to show the word (MotionS copy cell).
  return (
    <Pill
      variant="soft"
      onClick={copy}
      aria-label={iconOnly ? (copied ? "Copied" : label) : undefined}
      className={`min-h-9 px-3 text-[13px] ${copied ? "bg-[rgba(242,113,28,.14)]! text-[var(--accent)]! hover:bg-[rgba(242,113,28,.2)]!" : ""} ${className}`}
    >
      <M1Label labelKey={copied ? "copied" : "copy"}>
        {copied ? <><CheckGlyph size={13} />{!compact && "Copied"}</> : <><Copy aria-hidden="true" size={14} />{!iconOnly && label}</>}
      </M1Label>
    </Pill>
  );
}
