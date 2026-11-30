"use client";

import { useState } from "react";
import Image from "next/image";
import { motion, useReducedMotion } from "motion/react";
import { DEMO_TRACKS } from "@/lib/constants";

type SurfaceMode = "oled" | "glass" | "smoked";
type PlacementMode = "notch" | "pill";

const SURFACES: { id: SurfaceMode; label: string; bg: string }[] = [
  { id: "oled", label: "OLED", bg: "#050507" },
  { id: "glass", label: "Glass", bg: "rgba(18, 20, 28, 0.72)" },
  { id: "smoked", label: "Smoked", bg: "rgba(42, 46, 58, 0.64)" },
];

export function StyleCustomizerDemo() {
  const [surface, setSurface] = useState<SurfaceMode>("oled");
  const [placement, setPlacement] = useState<PlacementMode>("notch");
  const [showRim, setShowRim] = useState<boolean>(false);
  const [widthPct, setWidthPct] = useState<number>(78);
  const prefersReducedMotion = useReducedMotion();

  const currentSurface = SURFACES.find((s) => s.id === surface) ?? SURFACES[0];
  const sample = DEMO_TRACKS[1];

  return (
    <div className="space-y-4">
      {/* Lush Sunlit macOS Wallpaper Frame with Live Notch / Pill Preview */}
      <div className="relative flex h-[230px] flex-col items-center overflow-hidden rounded-[26px] shadow-[0_24px_60px_rgba(0,0,0,0.14)] ring-1 ring-black/[0.08]">
        <Image
          src="/images/hero-wallpaper.jpg"
          alt="Sunlit coastal hills macOS wallpaper"
          fill
          sizes="(max-width: 1040px) 100vw, 620px"
          className="object-cover"
        />

        {/* Subtle macOS menu bar */}
        <div className="relative z-10 flex h-7 w-full items-center justify-between bg-black/15 px-4 text-[10px] font-medium text-white/90 backdrop-blur-sm">
          <span> Finder</span>
          <span className="font-mono-tabular">9:41 AM</span>
        </div>

        <motion.div
          layout={!prefersReducedMotion}
          transition={
            prefersReducedMotion
              ? { duration: 0.1 }
              : { type: "spring", stiffness: 280, damping: 24 }
          }
          style={{
            width: `${widthPct}%`,
            backgroundColor: currentSurface.bg,
            borderColor: showRim ? "rgba(255,255,255,0.34)" : "transparent",
          }}
          className={`relative z-10 flex items-center gap-3 border px-3.5 py-3 backdrop-blur-xl transition-colors ${
            placement === "notch"
              ? "-mt-7 rounded-b-[18px] pt-3.5 shadow-[0_18px_36px_rgba(0,0,0,0.42)]"
              : "mt-8 rounded-full shadow-[0_18px_36px_rgba(0,0,0,0.38)]"
          }`}
        >
          <div className="relative h-8 w-8 shrink-0 overflow-hidden rounded-[7px] ring-1 ring-white/15">
            <Image
              src={sample.cover}
              alt={sample.title}
              fill
              sizes="32px"
              className="object-cover"
            />
          </div>
          <div className="min-w-0 flex-1">
            <p className="truncate text-[11.5px] font-semibold text-white">{sample.title}</p>
            <p className="truncate text-[10px] text-white/65">{sample.artist}</p>
          </div>
          <div className="flex h-3.5 items-end gap-[2px]">
            {[0, 1, 2, 3].map((b) => (
              <span key={b} className="eq-bar h-full w-[2px] rounded-full bg-[#30d158]" />
            ))}
          </div>
        </motion.div>
      </div>

      {/* Clean Borderless Controls sitting directly on canvas */}
      <div className="flex flex-wrap items-center justify-between gap-3 px-1 text-[12px]">
        {/* Surface Switcher */}
        <div className="tactile-inset flex items-center gap-0.5 rounded-full p-1">
          {SURFACES.map((item) => {
            const active = surface === item.id;
            return (
              <button
                key={item.id}
                type="button"
                onClick={() => setSurface(item.id)}
                className={`relative rounded-full px-3 py-1 text-[11.5px] font-medium transition-colors ${
                  active ? "text-[#111114]" : "text-[#63636a] hover:text-[#111114]"
                }`}
              >
                {active && (
                  <motion.span
                    layoutId="customizer-surface-pill"
                    transition={
                      prefersReducedMotion
                        ? { duration: 0.1 }
                        : { type: "spring", stiffness: 360, damping: 28 }
                    }
                    className="tactile-chip absolute inset-0 rounded-full"
                  />
                )}
                <span className="relative z-10">{item.label}</span>
              </button>
            );
          })}
        </div>

        {/* Placement Switcher */}
        <div className="tactile-inset flex items-center gap-0.5 rounded-full p-1">
          {(
            [
              { id: "notch", label: "Notch" },
              { id: "pill", label: "Floating Pill" },
            ] as const
          ).map((item) => {
            const active = placement === item.id;
            return (
              <button
                key={item.id}
                type="button"
                onClick={() => setPlacement(item.id)}
                className={`relative rounded-full px-3 py-1 text-[11.5px] font-medium transition-colors ${
                  active ? "text-[#111114]" : "text-[#63636a] hover:text-[#111114]"
                }`}
              >
                {active && (
                  <motion.span
                    layoutId="customizer-placement-pill"
                    transition={
                      prefersReducedMotion
                        ? { duration: 0.1 }
                        : { type: "spring", stiffness: 360, damping: 28 }
                    }
                    className="tactile-chip absolute inset-0 rounded-full"
                  />
                )}
                <span className="relative z-10">{item.label}</span>
              </button>
            );
          })}
        </div>

        {/* Rim & Width */}
        <div className="flex flex-1 items-center gap-3 sm:max-w-[200px]">
          <input
            type="range"
            min={62}
            max={90}
            value={widthPct}
            aria-label="Adjust notch width"
            onChange={(e) => setWidthPct(Number(e.target.value))}
            className="h-1 flex-1 cursor-pointer accent-[#111114]"
          />
          <button
            type="button"
            onClick={() => setShowRim((v) => !v)}
            className="tactile-chip shrink-0 rounded-full px-2.5 py-1 text-[11px] font-medium text-[#111114]"
          >
            {showRim ? "Rim: On" : "Rim: Off"}
          </button>
        </div>
      </div>
    </div>
  );
}
