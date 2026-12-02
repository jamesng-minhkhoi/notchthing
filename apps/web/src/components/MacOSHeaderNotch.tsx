"use client";

import { useEffect, useRef, useState } from "react";
import Link from "next/link";
import Image from "next/image";
import { AnimatePresence, motion, useReducedMotion } from "motion/react";
import {
  Check,
  CheckCircle2,
  ChevronDown,
  Clock,
  Download,
  FileText,
  Inbox,
  Menu,
  Music,
  Pause,
  Play,
  SkipBack,
  SkipForward,
  Sparkles,
  Timer,
  Volume2,
  VolumeX,
  Wifi,
  X,
} from "lucide-react";
import { AppleLogo } from "./BrandIcons";
import { useNotch } from "./NotchContext";
import { DEMO_TRACKS } from "@/lib/constants";

const HEADER_PLUGINS = [
  { id: "music", name: "Music Stash", desc: "YouTube, Spotify & local audio", icon: Music, tint: "text-[#16a34a]" },
  { id: "file-shelf", name: "Pocket", desc: "2×2 Mosaic, Quick Look & Clipboard", icon: Inbox, tint: "text-[#0284c7]" },
  { id: "quick-notes", name: "Quick Notes", desc: "Two-way Apple Notes sync", icon: FileText, tint: "text-[#d97706]" },
  { id: "agent-monitor", name: "AI Agent Monitor", desc: "Claude Code, Codex & MCP status", icon: Sparkles, tint: "text-[#9333ea]" },
  { id: "habit-tracker", name: "Habit Tracker", desc: "Streaks & 26-week heatmaps", icon: CheckCircle2, tint: "text-[#16a34a]" },
  { id: "focus-timer", name: "Focus Timer", desc: "Pomodoro countdown & +5m", icon: Timer, tint: "text-[#ea580c]" },
  { id: "world-clock", name: "World Clock", desc: "Remote team time zones", icon: Clock, tint: "text-[#2563eb]" },
] as const;

function formatMacClock(date: Date) {
  const weekday = date.toLocaleDateString("en-US", { weekday: "short" });
  const month = date.toLocaleDateString("en-US", { month: "short" });
  const day = date.getDate();
  const time = date.toLocaleTimeString("en-US", {
    hour: "numeric",
    minute: "2-digit",
  });
  return `${weekday} ${month} ${day}  ${time}`;
}

function formatSeconds(total: number) {
  const mins = Math.floor(total / 60);
  const secs = Math.floor(total % 60);
  return `${mins}:${secs.toString().padStart(2, "0")}`;
}

function MacBatteryIcon() {
  return (
    <svg
      width="22"
      height="11"
      viewBox="0 0 22 11"
      fill="none"
      aria-hidden="true"
      className="opacity-85"
    >
      <rect
        x="0.75"
        y="0.75"
        width="18.5"
        height="9.5"
        rx="2.6"
        stroke="currentColor"
        strokeWidth="1.1"
      />
      <rect x="2.5" y="2.5" width="15" height="6" rx="1.2" fill="currentColor" />
      <path d="M20.5 3.6V7.4C21.2 7.1 21.6 6.4 21.6 5.5C21.6 4.6 21.2 3.9 20.5 3.6Z" fill="currentColor" />
    </svg>
  );
}

function ControlCenterIcon() {
  return (
    <svg
      width="14"
      height="13"
      viewBox="0 0 14 13"
      fill="none"
      aria-hidden="true"
      className="opacity-85"
    >
      <rect x="0.75" y="1.25" width="12.5" height="4.2" rx="2.1" stroke="currentColor" strokeWidth="1.1" />
      <circle cx="10.8" cy="3.35" r="1.4" fill="currentColor" />
      <rect x="0.75" y="7.55" width="12.5" height="4.2" rx="2.1" stroke="currentColor" strokeWidth="1.1" />
      <circle cx="3.2" cy="9.65" r="1.4" fill="currentColor" />
    </svg>
  );
}

/**
 * Concave-ear Apple hardware notch silhouette (Option 1 — Apple Hardware Ear)
 * Matches NotchEarShape in apps/macos/Sources/NotchThing/Notch/NotchDropHelpers.swift
 */
function ConcaveEarCorners({
  earRadius,
  fill = "#050507",
}: {
  earRadius: number;
  fill?: string;
}) {
  return (
    <>
      <svg
        width={earRadius}
        height={earRadius}
        viewBox={`0 0 ${earRadius} ${earRadius}`}
        className="pointer-events-none absolute top-0 -left-[var(--ear)]"
        style={{ ["--ear" as string]: `${earRadius}px` }}
        aria-hidden="true"
      >
        <path
          d={`M 0 0 L ${earRadius} 0 L ${earRadius} ${earRadius} A ${earRadius} ${earRadius} 0 0 0 0 0 Z`}
          fill={fill}
        />
      </svg>
      <svg
        width={earRadius}
        height={earRadius}
        viewBox={`0 0 ${earRadius} ${earRadius}`}
        className="pointer-events-none absolute top-0 -right-[var(--ear)]"
        style={{ ["--ear" as string]: `${earRadius}px` }}
        aria-hidden="true"
      >
        <path
          d={`M 0 0 L ${earRadius} 0 A ${earRadius} ${earRadius} 0 0 0 0 ${earRadius} Z`}
          fill={fill}
        />
      </svg>
    </>
  );
}

export function MacOSHeaderNotch() {
  const {
    currentTrack,
    isPlaying,
    soundEnabled,
    isExpanded,
    isDraggingTrack,
    isDropHover,
    toastMessage,
    progress,
    setIsExpanded,
    setIsDropHover,
    togglePlay,
    toggleSound,
    stashTrack,
    nextTrack,
    prevTrack,
    seekTo,
  } = useNotch();

  const prefersReducedMotion = useReducedMotion();
  const [clock, setClock] = useState<string>("Mon Nov 30  9:41 AM");
  const [activeNotchPlugin, setActiveNotchPlugin] = useState<"music" | "focus" | "agent" | "shelf">("music");
  const [focusSec, setFocusSec] = useState<number>(24 * 60 + 18);
  const [focusRunning, setFocusRunning] = useState<boolean>(true);
  const [pluginsMenuOpen, setPluginsMenuOpen] = useState<boolean>(false);
  const [mobileSheetOpen, setMobileSheetOpen] = useState<boolean>(false);
  const pluginsMenuRef = useRef<HTMLDivElement | null>(null);
  const hoverCloseTimer = useRef<ReturnType<typeof setTimeout> | null>(null);

  useEffect(() => {
    if (!pluginsMenuOpen && !mobileSheetOpen) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === "Escape") {
        setPluginsMenuOpen(false);
        setMobileSheetOpen(false);
      }
    };
    const onPointerDown = (e: PointerEvent) => {
      if (pluginsMenuOpen && pluginsMenuRef.current && !pluginsMenuRef.current.contains(e.target as Node)) {
        setPluginsMenuOpen(false);
      }
    };
    document.addEventListener("keydown", onKeyDown);
    document.addEventListener("pointerdown", onPointerDown);
    return () => {
      document.removeEventListener("keydown", onKeyDown);
      document.removeEventListener("pointerdown", onPointerDown);
    };
  }, [pluginsMenuOpen, mobileSheetOpen]);

  useEffect(() => {
    if (!focusRunning) return;
    const id = setInterval(() => {
      setFocusSec((prev) => (prev > 0 ? prev - 1 : 0));
    }, 1000);
    return () => clearInterval(id);
  }, [focusRunning]);

  useEffect(() => {
    const update = () => setClock(formatMacClock(new Date()));
    update();
    const id = setInterval(update, 30_000);
    return () => clearInterval(id);
  }, []);

  const handleMouseEnter = () => {
    if (hoverCloseTimer.current) {
      clearTimeout(hoverCloseTimer.current);
      hoverCloseTimer.current = null;
    }
    setIsExpanded(true);
  };

  const handleMouseLeave = () => {
    if (isDraggingTrack) return;
    hoverCloseTimer.current = setTimeout(() => {
      setIsExpanded(false);
    }, 240);
  };

  const handleDragOver = (e: React.DragEvent) => {
    e.preventDefault();
    e.dataTransfer.dropEffect = "copy";
    setIsDropHover(true);
  };

  const handleDragLeave = () => {
    setIsDropHover(false);
  };

  const handleDrop = (e: React.DragEvent) => {
    e.preventDefault();
    const id = e.dataTransfer.getData("text/plain");
    const found = DEMO_TRACKS.find((t) => t.id === id) ?? DEMO_TRACKS[1];
    stashTrack(found);
  };

  const elapsedSeconds = Math.round(currentTrack.durationSeconds * progress);

  const springConfig = prefersReducedMotion
    ? { duration: 0.14 }
    : { type: "spring" as const, stiffness: 280, damping: 24, mass: 0.85 };

  const notchState =
    isDropHover || isDraggingTrack
      ? "drag"
      : isExpanded
        ? "expanded"
        : "collapsed";

  const notchDimensions =
    notchState === "expanded"
      ? { width: 406, height: 184, borderBottomLeftRadius: 22, borderBottomRightRadius: 22 }
      : notchState === "drag"
        ? { width: 312, height: 64, borderBottomLeftRadius: 16, borderBottomRightRadius: 16 }
        : { width: 228, height: 32, borderBottomLeftRadius: 12, borderBottomRightRadius: 12 };

  const earRadius = notchState === "expanded" ? 11 : notchState === "drag" ? 9 : 7;

  return (
    <header className="sticky top-0 z-50 w-full select-none">
      {/* Native Edge-to-Edge macOS Menu Bar (exact 32px height, flush with collapsed notch) */}
      <div className="relative h-8 w-full border-b border-black/[0.06] bg-[#f5f5f7]/76 backdrop-blur-2xl backdrop-saturate-150">
        <div className="flex h-full w-full items-center justify-between px-2.5 text-[13px] leading-none text-[#111114]">
          {/* Left: Apple Menu + Active App Name (Bold) + Native Menu Items (Regular) */}
          <div className="flex items-center gap-0.5">
            <Link
              href="/"
              aria-label="NotchThing Home"
              className="inline-flex h-6 items-center rounded-[4px] px-2 transition-colors hover:bg-black/[0.08]"
            >
              <AppleLogo className="h-[13.5px] w-[13.5px] -translate-y-[0.5px]" />
            </Link>

            <Link
              href="/"
              className="inline-flex h-6 items-center rounded-[4px] px-2 font-semibold tracking-[-0.01em] transition-colors hover:bg-black/[0.08]"
            >
              NotchThing
            </Link>

            <nav aria-label="Primary" className="hidden items-center gap-0.5 xl:flex">
              <Link
                href="/#features"
                className="inline-flex h-6 items-center rounded-[4px] px-2 font-normal text-[#111114]/90 transition-colors hover:bg-black/[0.08]"
              >
                Features
              </Link>
              <div
                ref={pluginsMenuRef}
                className="relative"
                onMouseEnter={() => setPluginsMenuOpen(true)}
                onMouseLeave={() => setPluginsMenuOpen(false)}
              >
                <button
                  type="button"
                  aria-expanded={pluginsMenuOpen}
                  aria-haspopup="menu"
                  onClick={() => setPluginsMenuOpen((v) => !v)}
                  onKeyDown={(e) => {
                    if (e.key === "Escape") setPluginsMenuOpen(false);
                  }}
                  className={`inline-flex h-6 items-center gap-1 rounded-[4px] px-2 font-normal text-[#111114]/90 transition-colors ${
                    pluginsMenuOpen ? "bg-black/[0.09]" : "hover:bg-black/[0.08]"
                  }`}
                >
                  <span>Plugins</span>
                  <ChevronDown
                    className={`h-3 w-3 opacity-60 transition-transform duration-150 ${
                      pluginsMenuOpen ? "rotate-180" : ""
                    }`}
                  />
                </button>

                <AnimatePresence>
                  {pluginsMenuOpen && (
                    <motion.div
                      role="menu"
                      initial={prefersReducedMotion ? { opacity: 0 } : { opacity: 0, y: -4, scale: 0.98 }}
                      animate={{ opacity: 1, y: 0, scale: 1 }}
                      exit={prefersReducedMotion ? { opacity: 0 } : { opacity: 0, y: -4, scale: 0.98 }}
                      transition={prefersReducedMotion ? { duration: 0.1 } : { type: "spring", stiffness: 420, damping: 32 }}
                      className="absolute top-full left-0 z-50 mt-1.5 w-[290px] rounded-[12px] border border-black/[0.08] bg-[#f5f5f7]/95 p-1.5 shadow-[0_18px_42px_rgba(0,0,0,0.16)] backdrop-blur-2xl"
                    >
                      <div className="px-2.5 pt-1 pb-1.5 text-[10.5px] font-semibold tracking-[0.04em] text-[#737373] uppercase">
                        Default Plugins
                      </div>
                      <div className="flex flex-col gap-0.5">
                        {HEADER_PLUGINS.map((plugin) => {
                          const Icon = plugin.icon;
                          return (
                            <Link
                              key={plugin.id}
                              href="/plugins"
                              role="menuitem"
                              onClick={() => setPluginsMenuOpen(false)}
                              className="flex items-center gap-2.5 rounded-[8px] px-2.5 py-1.5 transition-colors hover:bg-black/[0.06]"
                            >
                              <span className="flex h-6 w-6 shrink-0 items-center justify-center rounded-[6px] bg-white shadow-[0_1px_2px_rgba(0,0,0,0.06)] ring-1 ring-black/[0.05]">
                                <Icon className={`h-3.5 w-3.5 ${plugin.tint}`} strokeWidth={1.9} />
                              </span>
                              <span className="min-w-0 flex-1">
                                <span className="block text-[12px] font-medium text-[#111114]">
                                  {plugin.name}
                                </span>
                                <span className="block truncate text-[10.5px] text-[#737373]">
                                  {plugin.desc}
                                </span>
                              </span>
                            </Link>
                          );
                        })}
                      </div>
                      <div className="my-1.5 h-[1px] bg-black/[0.07]" />
                      <Link
                        href="/plugins"
                        role="menuitem"
                        onClick={() => setPluginsMenuOpen(false)}
                        className="flex items-center justify-between rounded-[7px] px-2.5 py-1.5 text-[12px] font-medium text-[#111114] transition-colors hover:bg-black/[0.06]"
                      >
                        <span>Browse All Plugins</span>
                        <span className="text-[#737373]">→</span>
                      </Link>
                      <Link
                        href="/docs"
                        role="menuitem"
                        onClick={() => setPluginsMenuOpen(false)}
                        className="flex items-center justify-between rounded-[7px] px-2.5 py-1.5 text-[12px] font-normal text-[#525252] transition-colors hover:bg-black/[0.06]"
                      >
                        <span>Build a Plugin (SDK Docs)</span>
                        <span className="text-[#737373]">→</span>
                      </Link>
                    </motion.div>
                  )}
                </AnimatePresence>
              </div>
              <Link
                href="/changelog"
                className="inline-flex h-6 items-center rounded-[4px] px-2 font-normal text-[#111114]/90 transition-colors hover:bg-black/[0.08]"
              >
                Changelog
              </Link>
              <Link
                href="/#faq"
                className="inline-flex h-6 items-center rounded-[4px] px-2 font-normal text-[#111114]/90 transition-colors hover:bg-black/[0.08]"
              >
                FAQ
              </Link>
            </nav>
          </div>

          {/* Right: Authentic macOS Status Icon Cluster + Live Date & Time */}
          <div className="flex items-center gap-0.5 text-[#111114]">
            {/* Native Menu Bar Download Action */}
            <Link
              href="/download"
              className="inline-flex h-6 items-center gap-1.5 rounded-[4px] px-2 text-[12px] font-medium text-[#111114] transition-colors hover:bg-black/[0.08]"
            >
              <Download className="h-[13px] w-[13px]" strokeWidth={1.8} />
              <span className="hidden sm:inline">Download</span>
            </Link>

            <button
              type="button"
              aria-label="Open navigation menu"
              onClick={() => setMobileSheetOpen(true)}
              className="inline-flex h-8 w-8 items-center justify-center rounded-[6px] text-[#111114] transition-transform active:scale-90 xl:hidden"
            >
              <Menu className="h-4 w-4" strokeWidth={1.8} />
            </button>

            {/* Live Audio Preview Toggle */}
            <button
              type="button"
              onClick={toggleSound}
              aria-label={soundEnabled ? "Mute ambient preview" : "Enable ambient preview"}
              title={soundEnabled ? "Sound preview on" : "Click to hear ambient preview"}
              className={`inline-flex h-6 items-center gap-1 rounded-[4px] px-2 transition-colors ${
                soundEnabled ? "bg-black/[0.09]" : "hover:bg-black/[0.08]"
              }`}
            >
              {soundEnabled ? (
                <Volume2 className="h-[14px] w-[14px] text-[#111114]" strokeWidth={1.75} />
              ) : (
                <VolumeX className="h-[14px] w-[14px] text-[#111114]/75" strokeWidth={1.75} />
              )}
              {soundEnabled && (
                <span className="h-1.5 w-1.5 rounded-full bg-[#30d158]" aria-hidden="true" />
              )}
            </button>

            {/* Decorative Native Status Icons (Wi-Fi, Battery, Control Center) */}
            <span
              className="hidden h-6 items-center px-1.5 opacity-85 lg:inline-flex"
              aria-hidden="true"
            >
              <Wifi className="h-[13.5px] w-[13.5px]" strokeWidth={1.9} />
            </span>

            <span
              className="hidden h-6 items-center px-1.5 xl:inline-flex"
              aria-hidden="true"
            >
              <MacBatteryIcon />
            </span>

            <span
              className="hidden h-6 items-center px-1.5 lg:inline-flex"
              aria-hidden="true"
            >
              <ControlCenterIcon />
            </span>

            {/* Authentic macOS Clock */}
            <span className="hidden h-6 items-center rounded-[4px] px-2 text-[12.5px] font-normal tracking-[-0.01em] text-[#111114] xl:inline-flex">
              {clock}
            </span>
          </div>
        </div>

        {/* Desktop Centered Interactive Concave-Ear Notch (Flush with 32px menu bar) */}
        <div className="pointer-events-none fixed top-0 left-1/2 z-50 hidden -translate-x-1/2 md:block">
          <motion.div
            onMouseEnter={handleMouseEnter}
            onMouseLeave={handleMouseLeave}
            onDragOver={handleDragOver}
            onDragLeave={handleDragLeave}
            onDrop={handleDrop}
            onClick={() => {
              if (!isExpanded) setIsExpanded(true);
            }}
            animate={notchDimensions}
            transition={springConfig}
            style={{
              backgroundColor: "#050507",
              boxShadow:
                notchState === "expanded"
                  ? "0 20px 44px rgba(0,0,0,0.34), 0 4px 12px rgba(0,0,0,0.22)"
                  : notchState === "drag"
                    ? "0 14px 32px rgba(0,0,0,0.32), 0 0 0 1.5px rgba(255,255,255,0.65)"
                    : "none",
            }}
            className="pointer-events-auto relative cursor-pointer text-[#ededef]"
          >
            <ConcaveEarCorners earRadius={earRadius} />

            <AnimatePresence mode="wait" initial={false}>
              {notchState === "drag" ? (
                <motion.div
                  key="drag"
                  initial={{ opacity: 0, filter: "blur(4px)" }}
                  animate={{ opacity: 1, filter: "blur(0px)" }}
                  exit={{ opacity: 0, filter: "blur(4px)" }}
                  transition={{ duration: 0.16 }}
                  className="flex h-full w-full items-center justify-center gap-2.5 px-4"
                >
                  <span className="inline-flex h-7 w-7 items-center justify-center rounded-full bg-white/12 text-[#30d158]">
                    <Download className="h-3.5 w-3.5" strokeWidth={2} />
                  </span>
                  <div className="text-left">
                    <p className="text-[12px] font-medium tracking-[-0.01em] text-white">
                      {isDropHover ? "Release to stash in NotchThing" : "Drop track here to stash"}
                    </p>
                    <p className="text-[10.5px] text-[#8e8e93]">
                      Saves locally to Inbox · Plays immediately
                    </p>
                  </div>
                </motion.div>
              ) : notchState === "expanded" ? (
                <motion.div
                  key="expanded"
                  initial={{ opacity: 0, filter: "blur(4px)" }}
                  animate={{ opacity: 1, filter: "blur(0px)" }}
                  exit={{ opacity: 0, filter: "blur(4px)" }}
                  transition={{ duration: 0.18 }}
                  className="flex h-full w-full flex-col justify-between px-4 pt-2.5 pb-3.5"
                >
                  {/* NotchOwl-Style Top Plugin Pill Switcher */}
                  <div className="flex items-center justify-center gap-1 border-b border-white/[0.07] pb-2">
                    {(
                      [
                        { id: "music", label: "Music" },
                        { id: "focus", label: "Focus" },
                        { id: "agent", label: "Agent" },
                        { id: "shelf", label: "Pocket" },
                      ] as const
                    ).map((tab) => {
                      const active = activeNotchPlugin === tab.id;
                      return (
                        <button
                          key={tab.id}
                          type="button"
                          onClick={(e) => {
                            e.stopPropagation();
                            setActiveNotchPlugin(tab.id);
                          }}
                          className={`rounded-full px-2.5 py-0.5 text-[10.5px] font-medium transition-colors ${
                            active
                              ? "bg-white/15 text-white"
                              : "text-[#8e8e93] hover:text-white"
                          }`}
                        >
                          {tab.label}
                        </button>
                      );
                    })}
                  </div>

                  {activeNotchPlugin === "focus" ? (
                    <div className="flex flex-1 items-center justify-between px-1">
                      <div>
                        <p className="text-[10.5px] font-medium text-[#ff9f0a]">Deep Work · Pomodoro</p>
                        <p className="font-mono-tabular text-[28px] font-medium tracking-[-0.03em] text-white">
                          {formatSeconds(focusSec)}
                        </p>
                      </div>
                      <div className="flex items-center gap-2">
                        <button
                          type="button"
                          onClick={(e) => {
                            e.stopPropagation();
                            setFocusSec((s) => s + 300);
                          }}
                          className="rounded-full bg-white/12 px-3 py-1.5 text-[11px] font-medium text-white hover:bg-white/20"
                        >
                          +5m
                        </button>
                        <button
                          type="button"
                          onClick={(e) => {
                            e.stopPropagation();
                            setFocusRunning((r) => !r);
                          }}
                          className="rounded-full bg-white px-3.5 py-1.5 text-[11px] font-medium text-[#050507]"
                        >
                          {focusRunning ? "Pause" : "Resume"}
                        </button>
                      </div>
                    </div>
                  ) : activeNotchPlugin === "agent" ? (
                    <div className="flex flex-1 flex-col justify-center gap-2.5 px-1">
                      <div className="flex items-center justify-between">
                        <div>
                          <p className="text-[12px] font-medium text-white">Claude Code · Running tests</p>
                          <p className="font-mono-tabular text-[10px] text-[#8e8e93]">
                            Local MCP · 127.0.0.1:41920
                          </p>
                        </div>
                        <span className="font-mono-tabular text-[11.5px] text-[#d8b4fe]">78%</span>
                      </div>
                      <div className="h-1.5 w-full overflow-hidden rounded-full bg-white/12">
                        <div className="h-full w-[78%] rounded-full bg-gradient-to-r from-[#bf5af2] to-[#30d158]" />
                      </div>
                    </div>
                  ) : activeNotchPlugin === "shelf" ? (
                    <div className="flex flex-1 items-center gap-2.5 px-1">
                      {[
                        { name: "Hero_v2.png", cover: "/covers/lofi-study.jpg" },
                        { name: "Spec.pdf", cover: "/covers/sailence-happy.jpg" },
                      ].map((f) => (
                        <div
                          key={f.name}
                          className="flex flex-col items-center gap-1 rounded-[10px] bg-white/[0.07] p-1.5"
                        >
                          <div className="relative h-11 w-11 overflow-hidden rounded-[7px]">
                            <Image src={f.cover} alt={f.name} fill sizes="44px" className="object-cover" />
                          </div>
                          <span className="max-w-[54px] truncate text-[9.5px] text-white/85">{f.name}</span>
                        </div>
                      ))}
                      <div className="flex h-[72px] flex-1 items-center justify-center rounded-[10px] border border-dashed border-white/20 text-[10.5px] text-[#8e8e93]">
                        Drop any file to stash
                      </div>
                    </div>
                  ) : (
                    <>
                  <div className="flex items-center gap-3 pt-1">
                    <div className="relative h-12 w-12 shrink-0 overflow-hidden rounded-[10px] ring-1 ring-white/12">
                      <Image
                        src={currentTrack.cover}
                        alt={`${currentTrack.title} cover`}
                        fill
                        sizes="48px"
                        className="object-cover"
                      />
                    </div>

                    <div className="min-w-0 flex-1">
                      <p className="truncate text-[13px] font-medium tracking-[-0.015em] text-[#ededef]">
                        {currentTrack.title}
                      </p>
                      <p className="truncate text-[11.5px] text-[#8e8e93]">
                        {currentTrack.artist} · {currentTrack.source}
                      </p>
                    </div>

                    {toastMessage ? (
                      <span className="inline-flex items-center gap-1 rounded-full bg-[#30d158]/16 px-2.5 py-1 text-[10.5px] font-medium text-[#30d158]">
                        <Check className="h-3 w-3" strokeWidth={2.5} />
                        {toastMessage}
                      </span>
                    ) : (
                      <div className="flex h-4 items-end gap-[2.5px] pr-1" aria-hidden="true">
                        {[0, 1, 2, 3].map((bar) => (
                          <span
                            key={bar}
                            className={`w-[2.5px] rounded-full bg-[#30d158] ${
                              isPlaying ? "eq-bar h-full" : "h-[4px] opacity-40"
                            }`}
                          />
                        ))}
                      </div>
                    )}
                  </div>

                  {/* Interactive Scrubber */}
                  <div className="mt-2 flex items-center gap-2">
                    <span className="font-mono-tabular w-9 text-[10px] text-[#8e8e93]">
                      {formatSeconds(elapsedSeconds)}
                    </span>
                    <button
                      type="button"
                      aria-label="Seek track position"
                      onClick={(e) => {
                        e.stopPropagation();
                        const rect = e.currentTarget.getBoundingClientRect();
                        seekTo((e.clientX - rect.left) / rect.width);
                      }}
                      className="group relative flex h-3 flex-1 items-center"
                    >
                      <span className="h-[3.5px] w-full overflow-hidden rounded-full bg-white/15">
                        <span
                          className="block h-full rounded-full bg-[#ededef] transition-all duration-150"
                          style={{ width: `${Math.round(progress * 100)}%` }}
                        />
                      </span>
                    </button>
                    <span className="font-mono-tabular w-9 text-right text-[10px] text-[#8e8e93]">
                      {currentTrack.durationLabel}
                    </span>
                  </div>

                  {/* Transport Controls */}
                  <div className="mt-1 flex items-center justify-between">
                    <span className="rounded-md bg-white/[0.07] px-2 py-0.5 text-[10px] font-medium text-[#a1a1aa]">
                      {currentTrack.folder}
                    </span>

                    <div className="flex items-center gap-2.5">
                      <button
                        type="button"
                        onClick={(e) => {
                          e.stopPropagation();
                          prevTrack();
                        }}
                        aria-label="Previous track"
                        className="rounded-full p-1.5 text-[#a1a1aa] transition-colors hover:bg-white/10 hover:text-white active:scale-90"
                      >
                        <SkipBack className="h-3.5 w-3.5 fill-current" />
                      </button>

                      <button
                        type="button"
                        onClick={(e) => {
                          e.stopPropagation();
                          togglePlay();
                        }}
                        aria-label={isPlaying ? "Pause" : "Play"}
                        className="flex h-7 w-7 items-center justify-center rounded-full bg-white text-[#050507] transition-transform active:scale-90"
                      >
                        {isPlaying ? (
                          <Pause className="h-3.5 w-3.5 fill-current" />
                        ) : (
                          <Play className="h-3.5 w-3.5 translate-x-[0.5px] fill-current" />
                        )}
                      </button>

                      <button
                        type="button"
                        onClick={(e) => {
                          e.stopPropagation();
                          nextTrack();
                        }}
                        aria-label="Next track"
                        className="rounded-full p-1.5 text-[#a1a1aa] transition-colors hover:bg-white/10 hover:text-white active:scale-90"
                      >
                        <SkipForward className="h-3.5 w-3.5 fill-current" />
                      </button>
                    </div>

                    <button
                      type="button"
                      onClick={(e) => {
                        e.stopPropagation();
                        toggleSound();
                      }}
                      className="text-[10.5px] font-medium text-[#8e8e93] transition-colors hover:text-white"
                    >
                      {soundEnabled ? "Audio On" : "Muted"}
                    </button>
                  </div>
                    </>
                  )}
                </motion.div>
              ) : (
                <motion.div
                  key="collapsed"
                  initial={{ opacity: 0 }}
                  animate={{ opacity: 1 }}
                  exit={{ opacity: 0 }}
                  transition={{ duration: 0.14 }}
                  className="flex h-full w-full items-center justify-between px-2.5"
                >
                  <div className="relative h-5 w-5 overflow-hidden rounded-[5px] ring-1 ring-white/15">
                    <Image
                      src={currentTrack.cover}
                      alt={`${currentTrack.title} cover`}
                      fill
                      sizes="20px"
                      className="object-cover"
                    />
                  </div>

                  {/* MacBook camera lens */}
                  <span
                    className="h-2.5 w-2.5 rounded-full bg-[#131318] ring-1 ring-white/[0.06]"
                    aria-hidden="true"
                  />

                  <div className="flex h-3 items-end gap-[2px]" aria-hidden="true">
                    {[0, 1, 2, 3].map((bar) => (
                      <span
                        key={bar}
                        className={`w-[2px] rounded-full bg-[#30d158] ${
                          isPlaying ? "eq-bar h-full" : "h-[3px] opacity-40"
                        }`}
                      />
                    ))}
                  </div>
                </motion.div>
              )}
            </AnimatePresence>
          </motion.div>
        </div>
      </div>

      {/* Mobile Compact Tap-to-Expand Notch Pill (< 768px) */}
      <div className="flex justify-center pt-2 md:hidden">
        <button
          type="button"
          onClick={togglePlay}
          className="inline-flex items-center gap-2.5 rounded-full bg-[#050507] px-3 py-1.5 text-[11.5px] text-[#ededef] shadow-md"
        >
          <span className="relative h-4 w-4 overflow-hidden rounded-[4px]">
            <Image
              src={currentTrack.cover}
              alt={currentTrack.title}
              fill
              sizes="16px"
              className="object-cover"
            />
          </span>
          <span className="max-w-[155px] truncate font-medium">{currentTrack.title}</span>
          <span className="flex h-2.5 items-end gap-[1.5px]" aria-hidden="true">
            {[0, 1, 2].map((bar) => (
              <span
                key={bar}
                className={`w-[2px] rounded-full bg-[#30d158] ${
                  isPlaying ? "eq-bar h-full" : "h-[3px] opacity-40"
                }`}
              />
            ))}
          </span>
        </button>
      </div>

      {/* Mobile-Native Bottom Sheet Drawer (< 768px) */}
      <AnimatePresence>
        {mobileSheetOpen && (
          <>
            <motion.div
              initial={{ opacity: 0 }}
              animate={{ opacity: 1 }}
              exit={{ opacity: 0 }}
              transition={{ duration: 0.18 }}
              onClick={() => setMobileSheetOpen(false)}
              className="fixed inset-0 z-50 bg-black/35 backdrop-blur-[4px] xl:hidden"
            />
            <motion.div
              role="dialog"
              aria-modal="true"
              aria-label="Mobile navigation"
              initial={prefersReducedMotion ? { opacity: 0 } : { y: "100%" }}
              animate={{ y: 0 }}
              exit={prefersReducedMotion ? { opacity: 0 } : { y: "100%" }}
              transition={prefersReducedMotion ? { duration: 0.14 } : { type: "spring", stiffness: 360, damping: 32 }}
              className="fixed inset-x-0 bottom-0 z-50 max-h-[82dvh] overflow-y-auto overscroll-contain rounded-t-[24px] bg-[#fafaf9] px-4 pt-2.5 pb-[calc(22px+env(safe-area-inset-bottom))] shadow-[0_-20px_50px_rgba(0,0,0,0.20)] xl:hidden"
            >
              <div className="mx-auto mb-3 h-1 w-10 rounded-full bg-black/15" />
              <div className="mb-2 flex items-center justify-between px-2">
                <span className="text-[11px] font-semibold tracking-[0.05em] text-[#737373] uppercase">
                  NotchThing
                </span>
                <button
                  type="button"
                  aria-label="Close navigation menu"
                  onClick={() => setMobileSheetOpen(false)}
                  className="inline-flex h-10 w-10 items-center justify-center rounded-full bg-black/[0.06] text-[#111114] active:scale-90"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>
              <div className="flex flex-col gap-1">
                {[
                  { label: "Features", href: "/#features" },
                  { label: "Plugins (7 Built-in)", href: "/plugins" },
                  { label: "SDK & Docs", href: "/docs" },
                  { label: "Changelog", href: "/changelog" },
                  { label: "Download for macOS", href: "/download" },
                ].map((item) => (
                  <Link
                    key={item.href}
                    href={item.href}
                    onClick={() => setMobileSheetOpen(false)}
                    className="flex min-h-[46px] items-center justify-between rounded-[12px] px-3 text-[15px] font-medium text-[#171717] active:bg-black/[0.06]"
                  >
                    <span>{item.label}</span>
                    <span className="text-[#737373]">→</span>
                  </Link>
                ))}
              </div>
            </motion.div>
          </>
        )}
      </AnimatePresence>
    </header>
  );
}
