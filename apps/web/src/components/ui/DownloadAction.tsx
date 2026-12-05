"use client";

import { useEffect, useRef, useState } from "react";
import { AppleLogo } from "@/components/BrandIcons";

type DownloadStep = "ready" | "starting" | "check";

export function DownloadAction({ href, label = "Download for Mac", className = "" }: { href: string; label?: string; className?: string }) {
  const [step, setStep] = useState<DownloadStep>("ready");
  const checkTimer = useRef<ReturnType<typeof setTimeout> | null>(null);

  useEffect(() => () => {
    if (checkTimer.current) clearTimeout(checkTimer.current);
  }, []);

  const begin = () => {
    if (checkTimer.current) clearTimeout(checkTimer.current);
    setStep("starting");
    checkTimer.current = setTimeout(() => setStep("check"), 1400);
  };

  const buttonLabel = step === "ready" ? label : step === "starting" ? "Starting download" : "Check your Downloads";

  return (
    <span className={`inline-flex flex-col items-start gap-2 ${className}`}>
      <a href={href} onClick={begin} className="m1-size inline-flex min-h-10 items-center justify-center gap-2 whitespace-nowrap rounded-full bg-[var(--pill)] px-[18px] text-sm font-medium text-[var(--paper)] no-underline transition-[transform,opacity] duration-300 ease-[cubic-bezier(.45,0,.55,1)] hover:opacity-90 active:scale-[.97] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--ink)]">
        {step === "ready" && <AppleLogo aria-hidden="true" className="h-4 w-3.5" />}
        <span className="m1-swap" key={step}>{buttonLabel}</span>
      </a>
      {step === "check" && <span className="text-[12px] text-white/80"><a className="underline underline-offset-4" href={href} onClick={begin}>Didn’t start? Try again</a></span>}
    </span>
  );
}
