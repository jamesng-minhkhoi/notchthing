"use client";

import { useEffect, useRef, useState, type ReactNode } from "react";
import Link from "next/link";
import { M1Label } from "./M1Label";
import { CheckGlyph, Pending } from "./Pending";

type InstallStep = "idle" | "opening" | "check" | "missed";
type Variant = "primary" | "soft";

const variants: Record<Variant, string> = {
  primary: "bg-[var(--pill)] text-[var(--paper)] hover:opacity-90",
  soft: "bg-white/[.08] text-[var(--ink)] hover:bg-white/[.13]",
};

const base = "m1-press inline-flex items-center justify-center whitespace-nowrap rounded-full px-3.5 text-[13.5px] font-medium no-underline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--ink)]";

/** Opens a notchthing:// deep link and reports what the browser can observe, never "Installed". */
export function InstallLink({
  href,
  label = "Install",
  icon,
  variant = "primary",
  size = "md",
  align = "start",
  className = "",
}: {
  href: string;
  label?: string;
  icon?: ReactNode;
  variant?: Variant;
  /** md is the 32px pane pill; sm is the 28px registry row pill. */
  size?: "md" | "sm";
  align?: "start" | "end";
  className?: string;
}) {
  const [step, setStep] = useState<InstallStep>("idle");
  const cleanup = useRef<(() => void) | null>(null);

  useEffect(() => () => cleanup.current?.(), []);

  const begin = () => {
    cleanup.current?.();
    setStep("opening");
    const onBlur = () => {
      cleanup.current?.();
      setStep("check");
    };
    const timer = setTimeout(() => {
      cleanup.current?.();
      setStep("missed");
    }, 2500);
    window.addEventListener("blur", onBlur, { once: true });
    cleanup.current = () => {
      window.removeEventListener("blur", onBlur);
      clearTimeout(timer);
      cleanup.current = null;
    };
  };

  const status = step === "opening" ? "Opening NotchThing" : step === "check" ? "Check NotchThing" : step === "missed" ? "NotchThing did not open" : "";

  return (
    <span className={`inline-flex flex-wrap items-center gap-x-3 gap-y-1.5 ${align === "end" ? "flex-row-reverse" : ""}`}>
      <a href={href} onClick={begin} className={`${base} ${size === "sm" ? "min-h-7" : "min-h-8"} ${variants[variant]} ${className}`}>
        <M1Label labelKey={step === "missed" ? "idle" : step}>
          {step === "opening" ? <Pending label="Opening NotchThing…" /> : step === "check" ? <><CheckGlyph size={13} />Check NotchThing</> : <>{icon}{label}</>}
        </M1Label>
      </a>
      {step === "missed" && (
        <Link href="/download" className="m1-swap text-[12.5px] text-[var(--muted)] underline underline-offset-4 hover:text-[var(--ink)]">
          Didn’t open? Get NotchThing
        </Link>
      )}
      <span aria-live="polite" className="sr-only">{status}</span>
    </span>
  );
}
