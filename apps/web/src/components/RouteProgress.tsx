"use client";

import { useEffect, useRef, useState } from "react";
import { usePathname } from "next/navigation";

const START = "notchthing:navigate";
const SHOW_DELAY = 150;
const MIN_SHOWN = 400;

/** For navigations that do not start from a link click (⌘K results call router.push). */
export function startNavigation(href: string) {
  window.dispatchEvent(new CustomEvent(START, { detail: href }));
}

function targetPath(href: string) {
  const url = new URL(href, window.location.href);
  return url.origin === window.location.origin ? url.pathname : null;
}

type Phase = "idle" | "waiting" | "running" | "done";

/**
 * Quiet line (R8Loader option B) for page changes: a 2px accent line on the top edge that shows
 * only when a page change takes longer than 150ms, eases toward 72%, holds at least 400ms once
 * shown, then completes in 150ms and fades in 200ms. Prefetched pages land first and show nothing.
 */
export function RouteProgress() {
  const pathname = usePathname();
  const [phase, setPhaseState] = useState<Phase>("idle");
  const phaseRef = useRef<Phase>("idle");
  const setPhase = (next: Phase) => { phaseRef.current = next; setPhaseState(next); };
  const timers = useRef<number[]>([]);
  const shownAt = useRef(0);
  const pending = useRef<string | null>(null);

  const clear = () => { timers.current.forEach(window.clearTimeout); timers.current = []; };
  const later = (ms: number, fn: () => void) => { timers.current.push(window.setTimeout(fn, ms)); };

  useEffect(() => {
    const begin = (path: string | null) => {
      // Same page, files (.dmg, .txt, .xml) and redirect routes never commit a new page.
      if (!path || path === window.location.pathname || /\.[a-z0-9]+$/i.test(path) || path === "/download/latest") return;
      clear();
      pending.current = path;
      setPhase("waiting");
      later(SHOW_DELAY, () => { shownAt.current = performance.now(); setPhase("running"); });
      later(8000, () => { pending.current = null; setPhase("idle"); });
    };
    const onClick = (event: MouseEvent) => {
      if (event.button !== 0 || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
      const link = (event.target as Element | null)?.closest?.("a[href]");
      if (!(link instanceof HTMLAnchorElement) || link.target === "_blank" || link.hasAttribute("download")) return;
      begin(targetPath(link.href));
    };
    const onStart = (event: Event) => begin(targetPath(String((event as CustomEvent<string>).detail)));
    // Capture phase: Next's <Link> calls preventDefault in its own handler, which runs first in bubble.
    window.addEventListener("click", onClick, true);
    window.addEventListener(START, onStart);
    return () => { window.removeEventListener("click", onClick, true); window.removeEventListener(START, onStart); clear(); };
  }, []);

  useEffect(() => {
    if (!pending.current) return;
    pending.current = null;
    clear();
    if (phaseRef.current !== "running") { setPhase("idle"); return; }
    const wait = Math.max(0, MIN_SHOWN - (performance.now() - shownAt.current));
    later(wait, () => setPhase("done"));
    later(wait + 350, () => setPhase("idle"));
    // eslint-disable-next-line react-hooks/exhaustive-deps -- runs once per committed route
  }, [pathname]);

  return <div aria-hidden="true" className="route-line" data-phase={phase} />;
}
