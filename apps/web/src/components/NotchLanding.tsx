"use client";

import { useEffect, useRef, useState } from "react";
import Link from "next/link";
import Image from "next/image";
import { AnimatePresence, motion, useReducedMotion } from "motion/react";
import { Check, Download, FileText, Image as ImageIcon, Link2, Pause, Play, Puzzle, SlidersHorizontal } from "lucide-react";
import { DEMO_TRACKS, LATEST_VERSION } from "@/lib/constants";
import { useNotch } from "./NotchContext";

const MAGNETIC_SPRING = { type: "spring" as const, stiffness: 360, damping: 28 };

function NotchMorphSVG({ bg }: { bg: string }) {
  const svgRef = useRef<SVGSVGElement | null>(null);
  const [size, setSize] = useState({ width: 444, height: 192 });

  useEffect(() => {
    const parent = svgRef.current?.parentElement;
    if (!parent || typeof ResizeObserver === "undefined") return;
    const update = () => {
      const w = Math.max(120, Math.round(parent.clientWidth));
      const h = Math.max(80, Math.round(parent.clientHeight));
      setSize((prev) => (prev.width === w && prev.height === h ? prev : { width: w, height: h }));
    };
    update();
    const ro = new ResizeObserver(update);
    ro.observe(parent);
    return () => ro.disconnect();
  }, []);

  const { width, height } = size;
  const ear = 11;
  const br = 24;
  const inset = 0.5;
  const ty = inset;
  const by = height - inset;
  const lx = ear + inset;
  const rx = width - ear - inset;
  const openPath = [
    `M ${lx - ear} ${ty}`,
    `C ${lx - ear * 0.38} ${ty}, ${lx} ${ty + ear * 0.35}, ${lx} ${ty + ear}`,
    `L ${lx} ${by - br}`,
    `C ${lx} ${by - br * 0.42}, ${lx + br * 0.42} ${by}, ${lx + br} ${by}`,
    `L ${rx - br} ${by}`,
    `C ${rx - br * 0.42} ${by}, ${rx} ${by - br * 0.42}, ${rx} ${by - br}`,
    `L ${rx} ${ty + ear}`,
    `C ${rx} ${ty + ear * 0.35}, ${rx + ear * 0.38} ${ty}, ${rx + ear} ${ty}`,
  ].join(" ");

  return (
    <svg
      ref={svgRef}
      aria-hidden="true"
      viewBox={`0 0 ${width} ${height}`}
      className="pointer-events-none absolute inset-0 h-full w-full overflow-visible"
    >
      <path d={`${openPath} Z`} fill={bg} />
      <path d={openPath} fill="none" stroke="rgba(255,255,255,0.14)" strokeWidth="1" />
    </svg>
  );
}

type PlinthTab = "music" | "focus" | "shelf" | "style";
type SurfaceMode = "oled" | "glass" | "smoked";

const SURFACES: { id: SurfaceMode; label: string; bg: string }[] = [
  { id: "oled", label: "OLED Black", bg: "#050507" },
  { id: "glass", label: "Frosted Glass", bg: "rgba(22, 24, 32, 0.84)" },
  { id: "smoked", label: "Smoked", bg: "rgba(44, 48, 60, 0.82)" },
];

const PICKER_FEATURES = [
  { id: "music", name: "Music Stash", desc: "Drop YouTube, Spotify & local audio", defaultOn: true },
  { id: "focus", name: "Focus Timer", desc: "Pomodoro dial with auto-pause on sleep", defaultOn: true },
  { id: "shelf", name: "Pocket", desc: "Drag-out file shelf & clipboard history", defaultOn: true },
  { id: "agents", name: "AI Agents", desc: "Live Claude Code, Codex & MCP status", defaultOn: false },
];

function formatMMSS(sec: number) {
  const m = Math.floor(sec / 60);
  const s = sec % 60;
  return `${m}:${s.toString().padStart(2, "0")}`;
}

export function NotchLanding({ latestVersion = LATEST_VERSION }: { latestVersion?: string } = {}) {
  const { currentTrack, isPlaying, togglePlay, selectTrack } = useNotch();
  const prefersReducedMotion = useReducedMotion();

  const [activeTab, setActiveTab] = useState<PlinthTab>("music");
  const [focusSec, setFocusSec] = useState<number>(24 * 60 + 18);
  const [focusRunning, setFocusRunning] = useState<boolean>(true);
  const [surface, setSurface] = useState<SurfaceMode>("oled");
  const [pillShape, setPillShape] = useState<"notch" | "pill">("notch");
  const [enabledFeatures, setEnabledFeatures] = useState<Record<string, boolean>>({
    music: true,
    focus: true,
    shelf: true,
    agents: false,
  });

  useEffect(() => {
    if (!focusRunning) return;
    const id = setInterval(() => {
      setFocusSec((prev) => (prev > 0 ? prev - 1 : 0));
    }, 1000);
    return () => clearInterval(id);
  }, [focusRunning]);

  const currentSurfaceBg =
    SURFACES.find((s) => s.id === surface)?.bg ?? "#050507";

  const activeFeatureCount = Object.values(enabledFeatures).filter(Boolean).length;

  return (
    <div className="relative overflow-x-clip">
      {/* Curated Daylight Yosemite Backdrop with Progressive Bottom Fade into #fafaf9 */}
      <div
        aria-hidden="true"
        className="pointer-events-none absolute inset-x-0 top-0 h-[560px] bg-cover bg-[center_24%]"
        style={{
          backgroundImage: "url('/hero-daylight.jpg')",
          WebkitMaskImage:
            "linear-gradient(to bottom, rgba(0,0,0,0.92) 0%, rgba(0,0,0,0.72) 38%, rgba(0,0,0,0.2) 74%, rgba(0,0,0,0) 100%)",
          maskImage:
            "linear-gradient(to bottom, rgba(0,0,0,0.92) 0%, rgba(0,0,0,0.72) 38%, rgba(0,0,0,0.2) 74%, rgba(0,0,0,0) 100%)",
        }}
      >
        <div
          className="absolute inset-0"
          style={{
            background:
              "linear-gradient(to bottom, rgba(250,250,249,0.22) 0%, rgba(250,250,249,0.60) 50%, rgba(250,250,249,0.96) 92%, rgba(250,250,249,1) 100%)",
          }}
        />
      </div>

      <div className="relative z-10 mx-auto max-w-[820px] px-6">
        {/* 1. Editorial Daylight Hero */}
        <section className="flex flex-col items-center pt-16 pb-10 text-center sm:pt-20 sm:pb-12">
          <div className="mb-6 h-14 w-14 overflow-hidden rounded-[14px] shadow-[0_12px_28px_rgba(0,0,0,0.16),0_2px_6px_rgba(0,0,0,0.08)] ring-1 ring-black/[0.06]">
            <Image
              src="/app-icon.svg"
              alt="NotchThing"
              width={56}
              height={56}
              priority
              className="h-full w-full object-cover"
            />
          </div>

          <h1 className="max-w-[520px] text-[34px] leading-[1.08] font-medium tracking-[-0.036em] text-[#171717] sm:text-[42px]">
            Make your Mac&apos;s notch yours.
          </h1>

          <p className="mt-3.5 max-w-[440px] text-[15px] leading-[1.58] font-normal text-[#525252]">
            Pick only what you use: Music, Focus Timer, Pocket, Habits, or AI Agents.
            Open source, modular, and local-first.
          </p>

          <div className="mt-7 flex flex-wrap items-center justify-center gap-2.5">
            <motion.div whileTap={prefersReducedMotion ? undefined : { scale: 0.96 }}>
              <Link
                href="/download"
                className="tactile-cta inline-flex h-10 items-center gap-2 rounded-full px-5 text-[13.5px] font-medium tracking-[-0.01em]"
              >
                <Download className="h-3.5 w-3.5" strokeWidth={1.8} />
                <span>Download for macOS</span>
              </Link>
            </motion.div>

            <motion.div whileTap={prefersReducedMotion ? undefined : { scale: 0.96 }}>
              <Link
                href="/plugins"
                className="tactile-ghost inline-flex h-10 items-center gap-1.5 rounded-full bg-white/80 px-4.5 text-[13.5px] font-medium backdrop-blur-sm"
              >
                <Puzzle className="h-3.5 w-3.5 text-[#737373]" strokeWidth={1.7} />
                <span>Browse Plugins</span>
              </Link>
            </motion.div>
          </div>

          <p className="mt-3 text-[11.5px] font-normal text-[#737373]">
            v{latestVersion} · Signed &amp; Apple-Notarized · macOS 14.2+ · Free &amp; Open Source
          </p>
        </section>

        {/* 2. Sculptural Hardware Plinth Centerpiece (Exact NotchMorphShape SVG + Real Daylight Bezel) */}
        <section className="tactile-card flex flex-col items-center overflow-hidden rounded-[28px] pb-7">
          <div
            className="relative flex w-full flex-col items-center bg-cover bg-[center_42%] pb-6"
            style={{ backgroundImage: "url('/hero-daylight.jpg')" }}
          >
            {/* Edge-to-edge macOS menu bar with notch anchored flush to top bezel */}
            <div className="flex h-7 w-full items-center justify-between border-b border-black/[0.06] bg-white/55 px-4 text-[11px] font-medium text-[#1c1c1e] backdrop-blur-md">
              <span className="truncate">
                 <span className="hidden sm:inline">&nbsp; Finder &nbsp; File &nbsp; Edit</span>
              </span>
              <span className="shrink-0">
                <span className="hidden sm:inline">Wi-Fi · </span>94%
              </span>
            </div>

            <div className="flex w-full justify-center px-3 sm:px-8">
              <motion.div
                layout={!prefersReducedMotion}
                transition={MAGNETIC_SPRING}
                style={pillShape === "pill" ? { backgroundColor: currentSurfaceBg } : undefined}
                className={`relative flex w-full max-w-[444px] flex-col justify-between text-[#ededef] ${
                  pillShape === "notch"
                    ? "mt-2 min-h-[184px] px-6 pt-4 pb-5 drop-shadow-[0_22px_48px_rgba(0,0,0,0.34)] sm:-mt-7 sm:min-h-[192px] sm:px-7 sm:pt-6"
                    : "mt-4 min-h-[156px] rounded-[24px] px-5 pt-4 pb-5 shadow-[0_22px_48px_rgba(0,0,0,0.28)] ring-1 ring-white/15"
                }`}
              >
              {pillShape === "notch" && <NotchMorphSVG bg={currentSurfaceBg} />}
              <div className="relative z-10 flex flex-1 flex-col justify-between">
          <AnimatePresence mode="wait" initial={false}>
            {activeTab === "music" && (
              <motion.div
                key="music"
                initial={prefersReducedMotion ? { opacity: 0 } : { opacity: 0, filter: "blur(4px)" }}
                animate={{ opacity: 1, filter: "blur(0px)" }}
                exit={prefersReducedMotion ? { opacity: 0 } : { opacity: 0, filter: "blur(4px)" }}
                transition={{ duration: 0.16 }}
                className="flex flex-1 flex-col justify-between gap-4"
              >
                <div className="flex items-center gap-3.5">
                  <div className="relative h-13 w-13 shrink-0 overflow-hidden rounded-[11px] ring-1 ring-white/15">
                    <Image
                      src={currentTrack.cover}
                      alt={currentTrack.title}
                      fill
                      sizes="52px"
                      className="object-cover"
                    />
                  </div>
                  <div className="min-w-0 flex-1">
                    <p className="truncate text-[13.5px] font-medium text-white">
                      {currentTrack.title}
                    </p>
                    <p className="mt-0.5 truncate text-[11.5px] font-normal text-[#8e8e93]">
                      {currentTrack.artist} · {currentTrack.source}
                    </p>
                  </div>
                  <button
                    type="button"
                    onClick={togglePlay}
                    aria-label={isPlaying ? "Pause preview" : "Play preview"}
                    className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-white text-[#050507] transition-transform active:scale-90"
                  >
                    {isPlaying ? (
                      <Pause className="h-3.5 w-3.5 fill-current" />
                    ) : (
                      <Play className="h-3.5 w-3.5 translate-x-[0.5px] fill-current" />
                    )}
                  </button>
                </div>

                {/* Quick track switcher dots using real YouTube tracks */}
                <div className="flex items-center justify-between gap-2 pt-1">
                  <div className="flex items-center gap-1.5">
                    {DEMO_TRACKS.map((t) => (
                      <button
                        key={t.id}
                        type="button"
                        onClick={() => selectTrack(t, true)}
                        title={t.title}
                        className={`relative h-6 w-6 overflow-hidden rounded-[6px] transition-all ${
                          currentTrack.id === t.id
                            ? "scale-105 ring-1.5 ring-white"
                            : "opacity-55 hover:opacity-100"
                        }`}
                      >
                        <Image src={t.cover} alt={t.title} fill sizes="24px" className="object-cover" />
                      </button>
                    ))}
                  </div>
                  <div className="flex h-3.5 items-end gap-[2.5px]" aria-hidden="true">
                    {[0, 1, 2, 3].map((b) => (
                      <span
                        key={b}
                        className={`w-[2.5px] rounded-full bg-[#30d158] ${
                          isPlaying ? "eq-bar h-full" : "h-[3px] opacity-40"
                        }`}
                      />
                    ))}
                  </div>
                </div>
              </motion.div>
            )}

            {activeTab === "focus" && (
              <motion.div
                key="focus"
                initial={prefersReducedMotion ? { opacity: 0 } : { opacity: 0, filter: "blur(4px)" }}
                animate={{ opacity: 1, filter: "blur(0px)" }}
                exit={prefersReducedMotion ? { opacity: 0 } : { opacity: 0, filter: "blur(4px)" }}
                transition={{ duration: 0.16 }}
                className="my-auto flex items-center justify-between gap-4"
              >
                <div>
                  <p className="text-[11px] font-medium text-[#ff9f0a]">Deep Work · Pomodoro</p>
                  <p className="font-mono-tabular mt-0.5 text-[34px] font-medium tracking-[-0.03em] text-white">
                    {formatMMSS(focusSec)}
                  </p>
                </div>
                <div className="flex items-center gap-2">
                  <button
                    type="button"
                    onClick={() => setFocusSec((s) => s + 300)}
                    className="rounded-full bg-white/12 px-3.5 py-2 text-[12px] font-medium text-white hover:bg-white/20"
                  >
                    +5m
                  </button>
                  <button
                    type="button"
                    onClick={() => setFocusRunning((r) => !r)}
                    className="rounded-full bg-white px-4 py-2 text-[12px] font-medium text-[#050507]"
                  >
                    {focusRunning ? "Pause" : "Start"}
                  </button>
                </div>
              </motion.div>
            )}

            {activeTab === "shelf" && (
              <motion.div
                key="shelf"
                initial={prefersReducedMotion ? { opacity: 0 } : { opacity: 0, filter: "blur(4px)", scale: 0.985 }}
                animate={{ opacity: 1, filter: "blur(0px)", scale: 1 }}
                exit={prefersReducedMotion ? { opacity: 0 } : { opacity: 0, filter: "blur(4px)", scale: 0.985 }}
                transition={{ duration: 0.16 }}
                className="my-auto grid grid-cols-2 gap-2 sm:grid-cols-4"
              >
                <div className="relative flex h-[76px] flex-col justify-end overflow-hidden rounded-[11px] bg-white/[0.08] p-2 ring-1 ring-white/10">
                  <Image src="/covers/lofi-study.jpg" alt="Shot.png" fill sizes="96px" className="object-cover opacity-80" />
                  <div className="relative z-10 flex items-center gap-1 text-[10px] font-medium text-white drop-shadow">
                    <ImageIcon className="h-3 w-3" />
                    <span className="truncate">Shot.png</span>
                  </div>
                </div>
                <div className="flex h-[76px] flex-col justify-between rounded-[11px] bg-[#0a84ff]/15 p-2 ring-1 ring-[#0a84ff]/30">
                  <Link2 className="h-3.5 w-3.5 text-[#5ac8fa]" />
                  <span className="truncate text-[10px] font-medium text-white/90">apple.com</span>
                </div>
                <div className="flex h-[76px] flex-col justify-between rounded-[11px] bg-[#30d158]/20 p-2 ring-1 ring-[#30d158]/35">
                  <span className="h-3.5 w-3.5 rounded-full bg-[#30d158]" />
                  <span className="font-mono-tabular truncate text-[10px] font-medium text-[#30d158]">#30D158</span>
                </div>
                <div className="flex h-[76px] flex-col justify-between rounded-[11px] bg-white/[0.07] p-2 ring-1 ring-white/10">
                  <FileText className="h-3.5 w-3.5 text-white/75" />
                  <span className="truncate text-[10px] font-medium text-white/85">Spec.pdf</span>
                </div>
              </motion.div>
            )}

            {activeTab === "style" && (
              <motion.div
                key="style"
                initial={prefersReducedMotion ? { opacity: 0 } : { opacity: 0, filter: "blur(4px)" }}
                animate={{ opacity: 1, filter: "blur(0px)" }}
                exit={prefersReducedMotion ? { opacity: 0 } : { opacity: 0, filter: "blur(4px)" }}
                transition={{ duration: 0.16 }}
                className="my-auto flex flex-col gap-3"
              >
                <div className="flex flex-col items-start gap-1.5 sm:flex-row sm:items-center sm:justify-between">
                  <span className="text-[11.5px] text-white/70">Surface</span>
                  <div className="flex flex-wrap gap-1.5">
                    {SURFACES.map((s) => (
                      <button
                        key={s.id}
                        type="button"
                        onClick={() => setSurface(s.id)}
                        className={`min-h-[30px] rounded-full px-2.5 py-1 text-[11px] font-medium transition-colors ${
                          surface === s.id
                            ? "bg-white text-[#050507]"
                            : "bg-white/10 text-white/75 hover:bg-white/15"
                        }`}
                      >
                        {s.label}
                      </button>
                    ))}
                  </div>
                </div>
                <div className="flex flex-col items-start gap-1.5 sm:flex-row sm:items-center sm:justify-between">
                  <span className="text-[11.5px] text-white/70">Shape</span>
                  <div className="flex flex-wrap gap-1.5">
                    {(
                      [
                        { id: "notch", label: "Hardware Notch" },
                        { id: "pill", label: "Floating Pill" },
                      ] as const
                    ).map((shape) => (
                      <button
                        key={shape.id}
                        type="button"
                        onClick={() => setPillShape(shape.id)}
                        className={`min-h-[30px] rounded-full px-2.5 py-1 text-[11px] font-medium transition-colors ${
                          pillShape === shape.id
                            ? "bg-white text-[#050507]"
                            : "bg-white/10 text-white/75 hover:bg-white/15"
                        }`}
                      >
                        {shape.label}
                      </button>
                    ))}
                  </div>
                </div>
              </motion.div>
            )}
          </AnimatePresence>
              </div>
            </motion.div>
            </div>
          </div>

        {/* Tactile Mechanical Switch Dock with Magnetic Spring Pill */}
        <div className="max-w-full overflow-x-auto px-2">
          <div className="tactile-inset mt-7 inline-flex gap-1 rounded-[14px] p-1">
          {(
            [
              { id: "music", label: "Music" },
              { id: "focus", label: "Focus Timer" },
              { id: "shelf", label: "Pocket" },
              { id: "style", label: "Customize" },
            ] as const
          ).map((tab) => {
            const active = activeTab === tab.id;
            return (
              <motion.button
                key={tab.id}
                type="button"
                whileTap={prefersReducedMotion ? undefined : { scale: 0.96 }}
                onClick={() => setActiveTab(tab.id)}
                className={`relative rounded-[10px] px-3.5 py-2 text-[12.5px] font-medium transition-colors ${
                  active ? "text-[#171717]" : "text-[#737373] hover:text-[#171717]"
                }`}
              >
                {active && (
                  <motion.span
                    layoutId="plinthTabIndicator"
                    transition={prefersReducedMotion ? { duration: 0.1 } : MAGNETIC_SPRING}
                    className="tactile-keycap absolute inset-0 rounded-[10px]"
                  />
                )}
                <span className="relative z-10">{tab.label}</span>
              </motion.button>
            );
          })}
          </div>
        </div>
      </section>

      {/* 3. Two Quiet Casual-User Studio Tiles (Zero Dev Jargon) */}
      <section id="features" className="mt-4 grid grid-cols-1 gap-3.5 sm:grid-cols-2">
        {/* Tile 1: Pick Only What You Want */}
        <div className="tactile-card flex flex-col justify-between gap-5 rounded-[22px] p-6">
          <div>
            <p className="text-[11px] font-medium text-[#a3a3a3]">Modular by design</p>
            <h2 className="mt-1 text-[17px] font-medium tracking-[-0.02em] text-[#171717]">
              No bloated all-in-one.
            </h2>
            <p className="mt-1.5 text-[13.5px] leading-[1.55] font-normal text-[#737373]">
              Turn on only what fits your day. Anything switched off uses zero battery and stays
              completely out of your way.
            </p>
          </div>

          <div className="space-y-2">
            {PICKER_FEATURES.map((item) => {
              const on = enabledFeatures[item.id];
              return (
                <button
                  key={item.id}
                  type="button"
                  onClick={() =>
                    setEnabledFeatures((prev) => ({ ...prev, [item.id]: !prev[item.id] }))
                  }
                  className="flex w-full items-center justify-between rounded-[11px] bg-[#f5f5f5] px-3 py-2 text-left transition-colors hover:bg-[#ededf0]"
                >
                  <div>
                    <p className="text-[12.5px] font-medium text-[#171717]">{item.name}</p>
                    <p className="text-[11px] font-normal text-[#737373]">{item.desc}</p>
                  </div>
                  <span
                    className={`flex h-5 w-5 shrink-0 items-center justify-center rounded-full transition-colors ${
                      on ? "bg-[#30d158] text-white" : "border border-black/15 bg-white"
                    }`}
                  >
                    {on && <Check className="h-3 w-3" strokeWidth={3} />}
                  </span>
                </button>
              );
            })}
            <p className="pt-1 text-[11px] font-normal text-[#a3a3a3]">
              {activeFeatureCount} of 4 enabled in your notch
            </p>
          </div>
        </div>

        {/* Tile 2: Deeply Customizable + Open Source Community */}
        <div className="tactile-card flex flex-col justify-between gap-5 rounded-[22px] p-6">
          <div>
            <p className="text-[11px] font-medium text-[#a3a3a3]">Open &amp; customizable</p>
            <h2 className="mt-1 text-[17px] font-medium tracking-[-0.02em] text-[#171717]">
              Never locked into one feature set.
            </h2>
            <p className="mt-1.5 text-[13.5px] leading-[1.55] font-normal text-[#737373]">
              Tune the size, surface, hover timing, and collapsed notch slots, or install new
              community-built plugins in one click from the open registry.
            </p>
          </div>

          <div className="space-y-3">
            <div className="flex flex-wrap gap-2">
              {[
                { k: "⌘K", label: "Quick Search" },
                { k: "⌘⇧V", label: "Paste Drop" },
                { k: "⌘,", label: "Customize" },
              ].map((sc) => (
                <span
                  key={sc.k}
                  className="tactile-keycap inline-flex items-center gap-1.5 rounded-[9px] px-2.5 py-1.5 text-[12px] font-medium text-[#171717]"
                >
                  <kbd className="font-mono-tabular text-[11px] text-[#737373]">{sc.k}</kbd>
                  <span>{sc.label}</span>
                </span>
              ))}
            </div>

            <div className="flex items-center justify-between rounded-[12px] bg-[#f5f5f5] px-3.5 py-3">
              <div className="flex items-center gap-2.5">
                <SlidersHorizontal className="h-4 w-4 text-[#171717]" strokeWidth={1.7} />
                <span className="text-[12.5px] font-medium text-[#171717]">
                  Open Plugin Directory
                </span>
              </div>
              <Link
                href="/plugins"
                className="text-[12px] font-medium text-[#737373] transition-colors hover:text-[#171717]"
              >
                Explore →
              </Link>
            </div>
          </div>
        </div>
      </section>

      {/* 4. Quiet 4-Item Casual FAQ */}
      <section id="faq" className="mt-16 grid grid-cols-1 gap-x-10 gap-y-7 sm:grid-cols-2">
        <div>
          <h3 className="text-[14px] font-medium text-[#171717]">Works without a notch?</h3>
          <p className="mt-1 text-[13px] leading-[1.58] font-normal text-[#737373]">
            Yes. NotchThing switches to a Floating Pill on external monitors or non-notch Macs.
          </p>
        </div>
        <div>
          <h3 className="text-[14px] font-medium text-[#171717]">Safe &amp; easy to install?</h3>
          <p className="mt-1 text-[13px] leading-[1.58] font-normal text-[#737373]">
            Signed with an Apple Developer ID, Apple-notarized, and kept up to date automatically
            with one click.
          </p>
        </div>
        <div>
          <h3 className="text-[14px] font-medium text-[#171717]">Light on battery?</h3>
          <p className="mt-1 text-[13px] leading-[1.58] font-normal text-[#737373]">
            Built natively for Apple Silicon. Disabled features use zero CPU, and idle views never
            drain your battery.
          </p>
        </div>
        <div>
          <h3 className="text-[14px] font-medium text-[#171717]">Free &amp; open source?</h3>
          <p className="mt-1 text-[13px] leading-[1.58] font-normal text-[#737373]">
            Yes: 100% local, zero accounts, zero tracking, and open source so anyone can contribute
            and build new plugins.
          </p>
        </div>
      </section>

      {/* 5. Quiet Studio Closing CTA */}
      <section className="mt-16 flex flex-col items-center border-t border-black/[0.06] pt-12 pb-6 text-center">
        <Link
          href="/download"
          className="tactile-cta inline-flex h-10 items-center gap-2 rounded-full px-6 text-[13.5px] font-medium"
        >
          <Download className="h-3.5 w-3.5" strokeWidth={1.8} />
          <span>Download NotchThing v{latestVersion}</span>
        </Link>
        <p className="mt-3 text-[11.5px] font-normal text-[#a3a3a3]">
          macOS 14.2+ (Sonoma or newer) · Apple Silicon
        </p>
      </section>
      </div>
    </div>
  );
}
