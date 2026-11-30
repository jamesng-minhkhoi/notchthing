"use client";

import { useState } from "react";
import Image from "next/image";
import { AnimatePresence, motion, useReducedMotion } from "motion/react";
import { ArrowDownToLine, Play, Search } from "lucide-react";
import { DEMO_TRACKS } from "@/lib/constants";
import { useNotch } from "./NotchContext";

const STEPS = [
  {
    id: "drop",
    number: "01",
    title: "Drop it in",
    desc: "Drag a link from your browser or an audio file from Finder straight into the notch. Or press ⌘⇧V anywhere.",
  },
  {
    id: "organize",
    number: "02",
    title: "Keep it organized",
    desc: "Open Spotlight with ⌘K to search, filter by folder, and drag tracks into the exact order you want.",
  },
  {
    id: "play",
    number: "03",
    title: "Play from the notch",
    desc: "Hover to peek controls, scrub the timeline, or switch tracks — then let it melt right back into the bezel.",
  },
] as const;

type StepId = (typeof STEPS)[number]["id"];

export function StepperSection() {
  const [activeStep, setActiveStep] = useState<StepId>("drop");
  const prefersReducedMotion = useReducedMotion();
  const { stashTrack, togglePlay, isPlaying, currentTrack } = useNotch();

  return (
    <section id="how-it-works" className="mx-auto max-w-[1040px] px-6 py-16 sm:py-20">
      <motion.div
        initial={prefersReducedMotion ? false : { opacity: 0, y: 12 }}
        whileInView={{ opacity: 1, y: 0 }}
        viewport={{ once: true, amount: 0.3 }}
        transition={{ duration: 0.4, ease: [0.22, 1, 0.36, 1] }}
        className="mb-10 max-w-[560px]"
      >
        <p className="text-[11.5px] font-medium tracking-[0.02em] text-[#8e8e93]">
          How it works
        </p>
        <h2 className="mt-1.5 text-[24px] leading-[1.16] font-medium tracking-[-0.028em] text-[#111114] sm:text-[28px]">
          Three calm gestures. Zero browser-tab hunting.
        </h2>
      </motion.div>

      {/* Clean Dividerless 3-Step Selector with subtle sliding pill indicator */}
      <div className="grid grid-cols-1 gap-6 md:grid-cols-3 md:gap-8">
        {STEPS.map((step) => {
          const isActive = activeStep === step.id;
          return (
            <button
              key={step.id}
              type="button"
              onClick={() => setActiveStep(step.id)}
              className="group relative pb-3 text-left transition-opacity"
            >
              <div className="flex items-center gap-2">
                <span
                  className={`font-mono-tabular text-[12px] font-semibold transition-colors ${
                    isActive ? "text-[#111114]" : "text-[#8e8e93] group-hover:text-[#63636a]"
                  }`}
                >
                  {step.number}
                </span>
                {isActive && (
                  <motion.span
                    layoutId="stepper-active-dot"
                    transition={
                      prefersReducedMotion
                        ? { duration: 0.1 }
                        : { type: "spring", stiffness: 360, damping: 28 }
                    }
                    className="h-1.5 w-1.5 rounded-full bg-[#30d158]"
                  />
                )}
              </div>

              <h3
                className={`mt-1.5 text-[15px] font-medium tracking-[-0.015em] transition-colors ${
                  isActive ? "text-[#111114]" : "text-[#63636a] group-hover:text-[#111114]"
                }`}
              >
                {step.title}
              </h3>

              <p
                className={`mt-1 text-[13.5px] leading-[1.55] transition-colors ${
                  isActive ? "text-[#63636a]" : "text-[#8e8e93]"
                }`}
              >
                {step.desc}
              </p>

              {isActive && (
                <motion.span
                  layoutId="stepper-active-line"
                  transition={
                    prefersReducedMotion
                      ? { duration: 0.1 }
                      : { type: "spring", stiffness: 340, damping: 30 }
                  }
                  className="absolute right-12 bottom-0 left-0 h-[2px] rounded-full bg-[#111114]"
                />
              )}
            </button>
          );
        })}
      </div>

      {/* Full-Bleed Lush macOS Desktop Photography Stage */}
      <motion.div
        initial={prefersReducedMotion ? false : { opacity: 0, y: 14 }}
        whileInView={{ opacity: 1, y: 0 }}
        viewport={{ once: true, amount: 0.2 }}
        transition={{ duration: 0.45, ease: [0.22, 1, 0.36, 1] }}
        className="relative mt-7 overflow-hidden rounded-[28px] shadow-[0_28px_70px_rgba(0,0,0,0.14)] ring-1 ring-black/[0.08]"
      >
        <div className="relative min-h-[370px] w-full sm:min-h-[430px]">
          <Image
            src="/images/hero-wallpaper.jpg"
            alt="Sunlit rolling coastal hills macOS wallpaper"
            fill
            sizes="(max-width: 1040px) 100vw, 1040px"
            className="object-cover"
          />

          <div className="relative z-10 flex h-8 w-full items-center justify-between bg-black/20 px-4 text-[11px] font-medium text-white/90 backdrop-blur-md">
            <div className="flex items-center gap-3.5">
              <span className="font-semibold"></span>
              <span className="font-semibold">Finder</span>
              <span className="hidden opacity-80 sm:inline">File</span>
              <span className="hidden opacity-80 sm:inline">Edit</span>
              <span className="hidden opacity-80 sm:inline">View</span>
            </div>
            <span className="font-mono-tabular opacity-90">Mon 9:41 AM</span>
          </div>

          <div className="relative z-10 flex min-h-[338px] flex-col items-center justify-between px-4 pb-8 sm:min-h-[398px]">
            <AnimatePresence mode="wait">
              {activeStep === "drop" && (
                <motion.div
                  key="drop"
                  initial={prefersReducedMotion ? { opacity: 0 } : { opacity: 0, filter: "blur(6px)", y: -6 }}
                  animate={{ opacity: 1, filter: "blur(0px)", y: 0 }}
                  exit={prefersReducedMotion ? { opacity: 0 } : { opacity: 0, filter: "blur(6px)", y: 6 }}
                  transition={{ duration: 0.22 }}
                  className="flex w-full flex-col items-center"
                >
                  <div className="-mt-8 flex w-[290px] items-center justify-center gap-2.5 rounded-b-[20px] border-x border-b border-white/35 bg-[#050507] px-5 pt-4 pb-4 text-white shadow-[0_20px_50px_rgba(0,0,0,0.45)]">
                    <ArrowDownToLine className="h-4 w-4 text-[#30d158]" strokeWidth={2} />
                    <span className="text-[12.5px] font-semibold">Release to stash in Inbox</span>
                  </div>

                  <motion.div
                    whileHover={prefersReducedMotion ? undefined : { y: -4 }}
                    transition={{ type: "spring", stiffness: 360, damping: 24 }}
                    className="mt-14 flex items-center gap-3 rounded-[15px] bg-[#0d0d11]/88 px-4 py-3 text-white shadow-[0_18px_40px_rgba(0,0,0,0.35)] backdrop-blur-xl ring-1 ring-white/15"
                  >
                    <div className="relative h-11 w-11 overflow-hidden rounded-[8px]">
                      <Image
                        src={DEMO_TRACKS[0].cover}
                        alt={DEMO_TRACKS[0].title}
                        fill
                        sizes="44px"
                        className="object-cover"
                      />
                    </div>
                    <div className="min-w-0">
                      <p className="truncate text-[13px] font-semibold">{DEMO_TRACKS[0].title}</p>
                      <p className="text-[11px] text-white/65">youtube.com/watch?v=HjdwKU5z8zk</p>
                    </div>
                  </motion.div>

                  <motion.button
                    type="button"
                    whileHover={prefersReducedMotion ? undefined : { scale: 1.02 }}
                    whileTap={prefersReducedMotion ? undefined : { scale: 0.97 }}
                    onClick={() => stashTrack(DEMO_TRACKS[0])}
                    className="mt-8 inline-flex h-9 items-center gap-2 rounded-full bg-white/90 px-4 text-[12.5px] font-semibold text-[#111114] shadow-md backdrop-blur-md"
                  >
                    <Play className="h-3.5 w-3.5 fill-current" />
                    <span>Stash this track into the live notch</span>
                  </motion.button>
                </motion.div>
              )}

              {activeStep === "organize" && (
                <motion.div
                  key="organize"
                  initial={prefersReducedMotion ? { opacity: 0 } : { opacity: 0, filter: "blur(6px)", scale: 0.98 }}
                  animate={{ opacity: 1, filter: "blur(0px)", scale: 1 }}
                  exit={prefersReducedMotion ? { opacity: 0 } : { opacity: 0, filter: "blur(6px)", scale: 0.98 }}
                  transition={{ duration: 0.22 }}
                  className="mt-10 w-full max-w-[440px] rounded-[18px] bg-[#0b0b0f]/86 p-4 text-[#ededef] shadow-[0_28px_64px_rgba(0,0,0,0.42)] backdrop-blur-2xl ring-1 ring-white/15"
                >
                  <div className="flex items-center gap-2 rounded-[10px] border border-white/10 bg-white/[0.07] px-3 py-2 text-[12.5px] text-white/70">
                    <Search className="h-3.5 w-3.5" />
                    <span>Search stashed tracks, artists, folders...</span>
                    <span className="font-mono-tabular ml-auto rounded bg-white/12 px-1.5 py-0.5 text-[10px] text-white">
                      ⌘K
                    </span>
                  </div>

                  <div className="mt-3 space-y-1.5">
                    {DEMO_TRACKS.slice(0, 3).map((t, i) => (
                      <div
                        key={t.id}
                        className={`flex items-center gap-3 rounded-[11px] px-2.5 py-2 ${
                          i === 0 ? "bg-white/[0.14]" : "bg-white/[0.04]"
                        }`}
                      >
                        <div className="relative h-9 w-9 shrink-0 overflow-hidden rounded-[7px]">
                          <Image
                            src={t.cover}
                            alt={t.title}
                            fill
                            sizes="36px"
                            className="object-cover"
                          />
                        </div>
                        <div className="min-w-0 flex-1">
                          <p className="truncate text-[12.5px] font-medium text-white">{t.title}</p>
                          <p className="truncate text-[11px] text-white/60">{t.artist}</p>
                        </div>
                        <span className="rounded-md bg-white/10 px-2 py-0.5 text-[10.5px] text-white/80">
                          {t.folder}
                        </span>
                      </div>
                    ))}
                  </div>
                </motion.div>
              )}

              {activeStep === "play" && (
                <motion.div
                  key="play"
                  initial={prefersReducedMotion ? { opacity: 0 } : { opacity: 0, filter: "blur(6px)", y: -6 }}
                  animate={{ opacity: 1, filter: "blur(0px)", y: 0 }}
                  exit={prefersReducedMotion ? { opacity: 0 } : { opacity: 0, filter: "blur(6px)", y: 6 }}
                  transition={{ duration: 0.22 }}
                  className="flex w-full flex-col items-center"
                >
                  <div className="-mt-8 w-full max-w-[360px] rounded-b-[24px] bg-[#050507] px-5 pt-4 pb-5 text-white shadow-[0_24px_60px_rgba(0,0,0,0.48)]">
                    <div className="flex items-center gap-3.5">
                      <div className="relative h-12 w-12 shrink-0 overflow-hidden rounded-[10px] ring-1 ring-white/15">
                        <Image
                          src={currentTrack.cover}
                          alt={currentTrack.title}
                          fill
                          sizes="48px"
                          className="object-cover"
                        />
                      </div>
                      <div className="min-w-0 flex-1">
                        <p className="truncate text-[13.5px] font-semibold text-white">
                          {currentTrack.title}
                        </p>
                        <p className="truncate text-[11.5px] text-[#8e8e93]">
                          {currentTrack.artist} · {currentTrack.source}
                        </p>
                      </div>
                      <div className="flex h-4 items-end gap-[2.5px]">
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
                  </div>

                  <motion.button
                    type="button"
                    whileHover={prefersReducedMotion ? undefined : { scale: 1.02 }}
                    whileTap={prefersReducedMotion ? undefined : { scale: 0.97 }}
                    onClick={togglePlay}
                    className="mt-24 inline-flex h-9 items-center gap-2 rounded-full bg-white/90 px-4 text-[12.5px] font-semibold text-[#111114] shadow-md backdrop-blur-md"
                  >
                    <Play className="h-3.5 w-3.5 fill-current" />
                    <span>{isPlaying ? "Pause live notch" : "Resume live notch"}</span>
                  </motion.button>
                </motion.div>
              )}
            </AnimatePresence>
          </div>
        </div>
      </motion.div>
    </section>
  );
}
