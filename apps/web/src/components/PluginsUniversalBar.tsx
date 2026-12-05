"use client";

import { useState, type FormEvent, useTransition } from "react";
import { useRouter } from "next/navigation";
import { parseCommunitySource } from "@/lib/community-plugins";
import { SceneCard } from "@/components/ui/SceneCard";
import { M1Label } from "@/components/ui/M1Label";
import { Pending } from "@/components/ui/Pending";

interface PluginsUniversalBarProps {
  initialInput?: string;
  hasError?: boolean;
}

export function PluginsUniversalBar({
  initialInput = "",
  hasError = false,
}: PluginsUniversalBarProps) {
  const router = useRouter();
  const [value, setValue] = useState(initialInput);
  const [isPending, startTransition] = useTransition();

  const parsed = parseCommunitySource(value);
  const inputClass = "plugin-source-input w-full min-w-0 bg-transparent text-[15px] text-[var(--paper)] placeholder:text-black/55 outline-none focus:outline-none focus-visible:outline-none";

  function handleSubmit(e: FormEvent<HTMLFormElement>) {
    e.preventDefault();
    if (!parsed) {
      Array.from(e.currentTarget.querySelectorAll("input")).find((input) => input.offsetParent !== null)?.focus();
      return;
    }
    if (parsed.kind === "zip") {
      window.location.href = parsed.deepLink;
      return;
    }
    startTransition(() => router.push(parsed.sharePath));
  }

  return (
    <SceneCard src="/scenes/ember.jpg" className="mt-7 min-h-[170px] px-3 sm:h-[200px] sm:min-h-0 sm:px-4">
      <form
        onSubmit={handleSubmit}
        className={`flex h-12 w-full max-w-[560px] items-center gap-2 rounded-full bg-[var(--pill)] p-1.5 pl-[14px] text-[var(--paper)] sm:h-[52px] sm:gap-3 sm:pl-5 shadow-[0_10px_30px_rgba(0,0,0,.25)] transition-shadow duration-150 ease-[cubic-bezier(.22,1,.36,1)] focus-within:shadow-[0_10px_30px_rgba(0,0,0,.25),0_0_0_4px_rgba(255,255,255,.28)] ${hasError ? "plugin-source-error" : ""}`}
      >
        <div className="flex min-w-0 flex-1 items-center gap-3">
          <svg aria-hidden="true" width="15" height="15" viewBox="0 0 16 16" fill="none" stroke="currentColor" strokeWidth="1.5" strokeLinecap="round" className="shrink-0 text-[rgba(16,18,15,.5)]"><path d="M8 3.5v9M3.5 8h9" /></svg>
          <input
            type="text"
            value={value}
            onChange={(e) => setValue(e.target.value)}
            placeholder="Paste owner/repo, a .zip, or registry.json"
            aria-label="Community plugin source URL or GitHub repository"
            className={`${inputClass} hidden sm:block`}
          />
          <input
            type="text"
            value={value}
            onChange={(e) => setValue(e.target.value)}
            placeholder="Paste a repo, .zip or feed"
            aria-label="Community plugin source URL or GitHub repository"
            className={`${inputClass} sm:hidden`}
          />
        </div>

        <button type="submit" disabled={isPending} className="m1-press inline-flex h-9 shrink-0 items-center rounded-full bg-[var(--paper)] px-3.5 hover:bg-[#2a2d27] text-[13.5px] font-medium text-[var(--ink)] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--paper)]">
          <M1Label labelKey={isPending ? "pending" : "check"}>{isPending ? <Pending label="Reading manifest…" /> : <>Check<svg aria-hidden="true" width="12" height="12" viewBox="0 0 16 16" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" className="m1-nudge -mr-0.5"><path d="M3 8h10M9 4l4 4-4 4" /></svg></>}</M1Label>
        </button>
      </form>

      <span aria-live="polite" className="sr-only">{isPending ? "Checking plugin source" : ""}</span>
    </SceneCard>
  );
}
