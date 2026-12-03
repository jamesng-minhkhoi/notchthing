"use client";

import { useEffect, useRef, type ReactNode } from "react";

interface MacBookMockupProps {
  children: ReactNode;
}

/**
 * Reusable MacBook hardware lid with concentric inner corner clip-path
 * and a 1180x737.5 (16:10) virtual desktop canvas scaled smoothly via ResizeObserver.
 */
export function MacBookMockup({ children }: MacBookMockupProps) {
  const screenRef = useRef<HTMLDivElement | null>(null);
  const virtualRef = useRef<HTMLDivElement | null>(null);

  useEffect(() => {
    const screen = screenRef.current;
    const virtual = virtualRef.current;
    if (!screen || !virtual) return;

    const sync = () => {
      const s = screen.clientWidth / 1180;
      if (s > 0) virtual.style.transform = `scale(${s.toFixed(6)})`;
    };
    sync();

    if (typeof ResizeObserver === "undefined") return;
    const ro = new ResizeObserver(sync);
    ro.observe(screen);
    return () => ro.disconnect();
  }, []);

  return (
    <div className="relative w-full min-w-0 [--mb-b:5px] [--mb-r:12px] sm:[--mb-b:9px] sm:[--mb-r:18px]">
      <div
        className="relative bg-[#0a0a0c] shadow-[0_22px_48px_rgba(0,0,0,0.18)]"
        style={{
          padding: "var(--mb-b)",
          paddingBottom: 0,
          borderTopLeftRadius: "var(--mb-r)",
          borderTopRightRadius: "var(--mb-r)",
        }}
      >
        <div
          ref={screenRef}
          className="relative aspect-[16/10] w-full overflow-hidden bg-[#1d2a3a]"
          style={{
            borderTopLeftRadius: "calc(var(--mb-r) - var(--mb-b))",
            borderTopRightRadius: "calc(var(--mb-r) - var(--mb-b))",
            clipPath:
              "inset(0 round calc(var(--mb-r) - var(--mb-b)) calc(var(--mb-r) - var(--mb-b)) 0 0)",
          }}
        >
          <div
            ref={virtualRef}
            className="absolute top-0 left-0 h-[737.5px] w-[1180px] origin-top-left overflow-hidden select-none"
          >
            {children}
          </div>
        </div>
      </div>

      {/* Aluminum base lip & subtle ground shadow */}
      <div
        className="relative -mx-2 h-2.5 rounded-b-[10px] sm:-mx-[18px] sm:h-3.5"
        style={{ background: "linear-gradient(180deg, #dcdcdc 0%, #b8b8b8 100%)" }}
      >
        <div className="absolute top-0 left-1/2 h-1 w-[90px] -translate-x-1/2 rounded-b-[6px] bg-black/[0.08] sm:w-[110px]" />
      </div>
      <div
        className="mx-auto h-4 w-[80%]"
        style={{ background: "radial-gradient(ellipse, rgba(0,0,0,0.09), transparent 72%)" }}
      />
    </div>
  );
}
