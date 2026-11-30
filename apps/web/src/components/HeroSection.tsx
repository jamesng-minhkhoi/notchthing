"use client";

import Link from "next/link";
import Image from "next/image";
import { motion, useReducedMotion } from "motion/react";
import { ArrowUp, Download, GripVertical, Play, Sparkles } from "lucide-react";
import { DEMO_TRACKS, type DemoTrack } from "@/lib/constants";
import { useNotch } from "./NotchContext";

export function HeroSection() {
  const { currentTrack, isPlaying, setIsDraggingTrack, stashTrack, setIsExpanded } = useNotch();
  const prefersReducedMotion = useReducedMotion();

  const handleDragStart = (e: React.DragEvent, track: DemoTrack) => {
    e.dataTransfer.setData("text/plain", track.id);
    e.dataTransfer.effectAllowed = "copy";
    setIsDraggingTrack(true);
  };

  const handleDragEnd = () => {
    setIsDraggingTrack(false);
  };

  return (
    <section className="relative mx-auto max-w-[1040px] px-6 pt-14 pb-16 sm:pt-20 sm:pb-20">
      <motion.div
        initial={prefersReducedMotion ? false : { opacity: 0, y: 10 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.4, ease: [0.22, 1, 0.36, 1] }}
        className="mx-auto flex max-w-[660px] flex-col items-center text-center"
      >
        {/* Upward Cue Pill pointing to the live sticky notch */}
        <motion.button
          type="button"
          whileHover={prefersReducedMotion ? undefined : { y: -1 }}
          whileTap={prefersReducedMotion ? undefined : { scale: 0.98 }}
          onClick={() => setIsExpanded(true)}
          className="tactile-chip group mb-6 inline-flex items-center gap-2 rounded-full px-3.5 py-1.5 text-[12px] font-medium text-[#63636a]"
        >
          <span className="h-1.5 w-1.5 rounded-full bg-[#30d158]" />
          <span>Hover the notch above — or drag any track up into it</span>
          <ArrowUp
            className="h-3.5 w-3.5 text-[#111114] transition-transform duration-200 group-hover:-translate-y-0.5"
            strokeWidth={2}
          />
        </motion.button>

        {/* Hero H1 */}
        <h1 className="text-[32px] leading-[1.1] font-medium tracking-[-0.032em] text-[#111114] sm:text-[42px]">
          Drop any music into your Mac&apos;s notch.
        </h1>

        {/* Warm Editorial Lead */}
        <p className="mt-3.5 max-w-[470px] text-[14.5px] leading-[1.6] font-normal text-[#63636a] sm:text-[15.5px]">
          Drag a YouTube, Spotify, or SoundCloud link — or any audio file — straight into your
          MacBook&apos;s notch. Stash it locally, organize it fast, and play it back without breaking
          flow.
        </p>

        {/* Primary CTA + Secondary Action */}
        <div className="mt-6 flex flex-wrap items-center justify-center gap-2.5">
          <Link
            href="/download"
            className="tactile-cta inline-flex h-10 items-center gap-2 rounded-full px-5 text-[13px] font-medium tracking-[-0.01em]"
          >
            <Download className="h-3.5 w-3.5" strokeWidth={1.75} />
            <span>Download for macOS</span>
          </Link>

          <button
            type="button"
            onClick={() => stashTrack(DEMO_TRACKS[1])}
            className="tactile-ghost inline-flex h-10 items-center gap-2 rounded-full px-4.5 text-[13px] font-medium"
          >
            <Sparkles className="h-3.5 w-3.5 text-[#63636a]" strokeWidth={1.6} />
            <span>Try stashing a track</span>
          </button>
        </div>

        <p className="mt-3 text-[11.5px] text-[#8e8e93]">
          Free during Beta · macOS 14.2+ Apple Silicon · 100% local library
        </p>
      </motion.div>

      {/* Large Editorial Photography Showcase with Floating Draggable Track Chips */}
      <motion.div
        initial={prefersReducedMotion ? false : { opacity: 0, y: 16 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.5, delay: 0.08, ease: [0.22, 1, 0.36, 1] }}
        className="relative mt-12 overflow-hidden rounded-[28px] shadow-[0_28px_70px_rgba(0,0,0,0.12)] ring-1 ring-black/[0.06]"
      >
        <div className="relative aspect-[16/10] w-full sm:aspect-[16/9]">
          <Image
            src="/images/studio-desk.jpg"
            alt="Sunlit minimal oak desk with ceramic cup and studio headphones"
            fill
            priority
            sizes="(max-width: 1040px) 100vw, 1040px"
            className="object-cover"
          />

          <div
            className="pointer-events-none absolute inset-0 bg-gradient-to-b from-black/10 via-transparent to-black/35"
            aria-hidden="true"
          />

          <div className="absolute top-4 left-1/2 hidden -translate-x-1/2 sm:block">
            <span className="inline-flex items-center gap-2 rounded-full bg-black/45 px-3.5 py-1.5 text-[11.5px] font-medium text-white/95 backdrop-blur-md ring-1 ring-white/15">
              <span>Grab any track below and drag it straight up into the sticky notch</span>
              <ArrowUp className="h-3 w-3 text-[#30d158]" strokeWidth={2.5} />
            </span>
          </div>

          <div className="absolute inset-x-4 bottom-4 sm:inset-x-6 sm:bottom-6">
            <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2 lg:grid-cols-4">
              {DEMO_TRACKS.map((track) => {
                const isActive = currentTrack.id === track.id;
                return (
                  <motion.div
                    key={track.id}
                    whileHover={prefersReducedMotion ? undefined : { y: -3, scale: 1.01 }}
                    whileTap={prefersReducedMotion ? undefined : { scale: 0.98 }}
                    transition={{ type: "spring", stiffness: 420, damping: 28 }}
                    draggable
                    onDragStart={(e) => handleDragStart(e as unknown as React.DragEvent, track)}
                    onDragEnd={handleDragEnd}
                    onClick={() => stashTrack(track)}
                    role="button"
                    tabIndex={0}
                    onKeyDown={(e) => {
                      if (e.key === "Enter" || e.key === " ") {
                        e.preventDefault();
                        stashTrack(track);
                      }
                    }}
                    aria-label={`Drag or click to stash ${track.title} by ${track.artist}`}
                    className={`group flex cursor-grab items-center gap-2.5 rounded-[14px] bg-white/88 p-2.5 text-left backdrop-blur-xl transition-shadow duration-150 hover:bg-white active:cursor-grabbing ${
                      isActive
                        ? "shadow-[0_12px_30px_rgba(0,0,0,0.22)] ring-2 ring-[#111114]/80"
                        : "shadow-[0_8px_22px_rgba(0,0,0,0.14)] ring-1 ring-white/70"
                    }`}
                  >
                    <div className="relative h-11 w-11 shrink-0 overflow-hidden rounded-[9px] ring-1 ring-black/[0.08]">
                      <Image
                        src={track.cover}
                        alt={`${track.title} cover`}
                        fill
                        sizes="44px"
                        className="object-cover transition-transform duration-300 group-hover:scale-105"
                      />
                      <span className="absolute inset-0 flex items-center justify-center bg-black/30 opacity-0 transition-opacity group-hover:opacity-100">
                        <Play className="h-3.5 w-3.5 fill-white text-white" />
                      </span>
                    </div>

                    <div className="min-w-0 flex-1">
                      <div className="flex items-center gap-1.5">
                        {isActive && isPlaying && (
                          <span className="h-1.5 w-1.5 shrink-0 rounded-full bg-[#30d158]" />
                        )}
                        <p className="truncate text-[12.5px] font-semibold tracking-[-0.01em] text-[#111114]">
                          {track.title}
                        </p>
                      </div>
                      <div className="mt-0.5 flex items-center gap-1.5 text-[11px] text-[#63636a]">
                        <span className="truncate">{track.artist}</span>
                        <span>·</span>
                        <span className="font-mono-tabular shrink-0">{track.durationLabel}</span>
                      </div>
                    </div>

                    <GripVertical
                      className="h-3.5 w-3.5 shrink-0 text-[#8e8e93] transition-colors group-hover:text-[#111114]"
                      strokeWidth={1.75}
                    />
                  </motion.div>
                );
              })}
            </div>
          </div>
        </div>
      </motion.div>
    </section>
  );
}
