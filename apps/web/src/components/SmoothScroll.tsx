"use client";

import { useEffect } from "react";
import { usePathname } from "next/navigation";
import Lenis from "lenis";
import "lenis/dist/lenis.css";

let lenis: Lenis | null = null;
const easeOut = (t: number) => 1 - Math.pow(1 - t, 3);

/** Stops wheel smoothing while an overlay (menu, ⌘K) owns scrolling; returns the resume call. */
export function pauseSmoothScroll() {
  lenis?.stop();
  return () => lenis?.start();
}

/**
 * Smooth scroll (R8Scroll option B): Lenis eases wheel and trackpad input (lerp 0.1) on pointer
 * devices. Touch stays native (syncTouch off). Off under reduced motion. In-page # links glide
 * for 1s and land 24px below the top. Panes and overlays opt out with data-lenis-prevent.
 */
export function SmoothScroll() {
  const pathname = usePathname();

  useEffect(() => {
    const reduce = window.matchMedia("(prefers-reduced-motion: reduce)");
    const start = () => {
      if (reduce.matches || lenis) return;
      lenis = new Lenis({ lerp: 0.1, autoRaf: true, anchors: { offset: -24, duration: 1, easing: easeOut } });
    };
    const stop = () => { lenis?.destroy(); lenis = null; };
    const onChange = () => (reduce.matches ? stop() : start());
    start();
    reduce.addEventListener("change", onChange);
    return () => { reduce.removeEventListener("change", onChange); stop(); };
  }, []);

  // A route change scrolls natively (top, or back/forward restore): drop any glide still in flight.
  useEffect(() => {
    if (!lenis) return;
    lenis.stop();
    lenis.start();
  }, [pathname]);

  return null;
}
