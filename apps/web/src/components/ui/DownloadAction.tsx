"use client";

import { useEffect, useRef, useState } from "react";
import { AppleLogo } from "@/components/BrandIcons";
import { M1Label } from "./M1Label";
import { CheckGlyph, Pending } from "./Pending";

type DownloadStep = "ready" | "starting" | "check";

/**
 * The page cannot observe the download, so "Starting download…" is a timed 1.4s state; the end
 * state asks the user to check (with a retry link) and returns to rest after 2s. Never "Downloaded".
 */
export function DownloadAction({ href, label = "Download for Mac", className = "" }: { href: string; label?: string; className?: string }) {
  const [step, setStep] = useState<DownloadStep>("ready");
  const timers = useRef<Array<ReturnType<typeof setTimeout>>>([]);

  const clear = () => {
    timers.current.forEach(clearTimeout);
    timers.current = [];
  };
  useEffect(() => clear, []);

  const begin = () => {
    clear();
    setStep("starting");
    timers.current.push(setTimeout(() => setStep("check"), 1400), setTimeout(() => setStep("ready"), 3400));
  };

  return (
    <span className={`relative inline-flex flex-col items-start ${className}`}>
      <a href={href} onClick={begin} className="m1-press inline-flex min-h-10 items-center justify-center whitespace-nowrap rounded-full bg-[var(--pill)] px-[18px] text-sm font-medium text-[var(--paper)] no-underline hover:opacity-90 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--ink)]">
        <M1Label labelKey={step}>
          {step === "starting" ? <Pending label="Starting download…" shimmer /> : step === "check" ? <><CheckGlyph />Check your Downloads</> : <><AppleLogo aria-hidden="true" className="h-4 w-3.5" />{label}</>}
        </M1Label>
      </a>
      {step === "check" && (
        <span className="m1-swap absolute left-0 top-full mt-2 whitespace-nowrap text-[12.5px] text-white [text-shadow:0_1px_8px_rgba(0,0,0,.45)]">
          Didn’t start? <a className="underline underline-offset-4" href={href} onClick={begin}>Try again</a>
        </span>
      )}
      <span aria-live="polite" className="sr-only">{step === "starting" ? "Starting download" : step === "check" ? "Check your Downloads folder" : ""}</span>
    </span>
  );
}
