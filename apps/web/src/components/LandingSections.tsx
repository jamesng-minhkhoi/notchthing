"use client";

import { useState } from "react";
import Link from "next/link";
import Image from "next/image";
import { motion, useReducedMotion } from "motion/react";
import { Download, HardDrive, Keyboard } from "lucide-react";
import { DEMO_TRACKS, FAQ_ITEMS, KEYBOARD_SHORTCUTS } from "@/lib/constants";
import { SpotlightDemo } from "./SpotlightDemo";
import { StyleCustomizerDemo } from "./StyleCustomizerDemo";
import { useNotch } from "./NotchContext";
import {
  SoundCloudBrandIcon,
  SpotifyBrandIcon,
  YouTubeBrandIcon,
} from "./BrandIcons";

const SOURCES = [
  {
    id: "youtube",
    label: "YouTube",
    hint: "Drop any YouTube video, live radio, or playlist URL.",
    icon: YouTubeBrandIcon,
  },
  {
    id: "spotify",
    label: "Spotify",
    hint: "Paste Spotify track or album links straight into your stash.",
    icon: SpotifyBrandIcon,
  },
  {
    id: "soundcloud",
    label: "SoundCloud",
    hint: "Stash DJ sets, ambient mixes, and indie tracks in one drag.",
    icon: SoundCloudBrandIcon,
  },
  {
    id: "local",
    label: "Local Audio",
    hint: "Drag MP3, M4A, WAV, FLAC, or AIFF files right from Finder.",
    icon: HardDrive,
  },
] as const;

export function FeaturesSplitSection() {
  const [activeSource, setActiveSource] = useState<string>("youtube");
  const [pressedKey, setPressedKey] = useState<string | null>(null);
  const prefersReducedMotion = useReducedMotion();
  const { stashTrack, togglePlay, setIsExpanded } = useNotch();

  const currentSourceHint =
    SOURCES.find((s) => s.id === activeSource)?.hint ?? SOURCES[0].hint;

  const triggerShortcut = (keys: string) => {
    setPressedKey(keys);
    setTimeout(() => setPressedKey((prev) => (prev === keys ? null : prev)), 420);

    if (keys === "⌘K") {
      const el = document.getElementById("spotlight-demo");
      el?.scrollIntoView({ behavior: "smooth", block: "center" });
      const input = el?.querySelector("input");
      if (input) setTimeout(() => input.focus(), 260);
    } else if (keys === "⌘⇧V") {
      const random = DEMO_TRACKS[Math.floor(Math.random() * DEMO_TRACKS.length)];
      stashTrack(random);
    } else if (keys === "↵") {
      togglePlay();
      setIsExpanded(true);
    } else if (keys === "⌘,") {
      document.getElementById("customizer-demo")?.scrollIntoView({
        behavior: "smooth",
        block: "center",
      });
    }
  };

  return (
    <section id="features" className="mx-auto max-w-[1040px] px-6 py-16 sm:py-20">
      <motion.div
        initial={prefersReducedMotion ? false : { opacity: 0, y: 12 }}
        whileInView={{ opacity: 1, y: 0 }}
        viewport={{ once: true, amount: 0.3 }}
        transition={{ duration: 0.4, ease: [0.22, 1, 0.36, 1] }}
        className="mb-14 max-w-[560px]"
      >
        <p className="text-[11.5px] font-medium tracking-[0.02em] text-[#8e8e93]">
          Built for Mac craft
        </p>
        <h2 className="mt-1.5 text-[24px] leading-[1.16] font-medium tracking-[-0.028em] text-[#111114] sm:text-[28px]">
          Feels like macOS shipped it.
        </h2>
      </motion.div>

      {/* Open Editorial 50/50 Splits (zero wrapper cards, tight natural rhythm) */}
      <div className="space-y-20 sm:space-y-24">
        {/* Split 1: Spotlight + Liquid Reorder */}
        <motion.div
          initial={prefersReducedMotion ? false : { opacity: 0, y: 14 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.2 }}
          transition={{ duration: 0.45, ease: [0.22, 1, 0.36, 1] }}
          className="grid items-center gap-10 lg:grid-cols-12 lg:gap-14"
        >
          <div className="space-y-4 lg:col-span-5">
            <button
              type="button"
              onClick={() => triggerShortcut("⌘K")}
              title="Press ⌘K anywhere on this page"
              className="tactile-keycap tactile-keycap-interactive font-mono-tabular inline-flex items-center rounded-[7px] px-2.5 py-1 text-[11.5px] font-semibold text-[#111114]"
            >
              ⌘K
            </button>
            <h3 className="text-[20px] leading-[1.22] font-medium tracking-[-0.022em] text-[#111114] sm:text-[23px]">
              Spotlight Library &amp; Liquid Reorder
            </h3>
            <p className="text-[14px] leading-[1.6] text-[#63636a]">
              Press <span className="font-mono-tabular font-medium text-[#111114]">⌘K</span> from
              any app to search your stash by title, artist, or folder. Drag tracks into the exact
              order you want with fluid spring physics, or click any row to play it in your notch.
            </p>
            <ul className="space-y-1.5 pt-1 text-[13px] text-[#63636a]">
              <li>• Instant filtering across Inbox, Focus &amp; Chill</li>
              <li>• Drag-to-reorder handles across every tab</li>
              <li>• Export your entire library to JSON or M3U anytime</li>
            </ul>
          </div>

          <div className="lg:col-span-7">
            <SpotlightDemo />
          </div>
        </motion.div>

        {/* Split 2: Tailored to your bezel */}
        <motion.div
          id="customizer-demo"
          initial={prefersReducedMotion ? false : { opacity: 0, y: 14 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.2 }}
          transition={{ duration: 0.45, ease: [0.22, 1, 0.36, 1] }}
          className="grid items-center gap-10 lg:grid-cols-12 lg:gap-14"
        >
          <div className="order-2 lg:order-1 lg:col-span-7">
            <StyleCustomizerDemo />
          </div>

          <div className="order-1 space-y-4 lg:order-2 lg:col-span-5">
            <span className="inline-flex items-center gap-1.5 rounded-full bg-[#30d158]/12 px-3 py-1 text-[11.5px] font-semibold text-[#1c8a38]">
              <span className="h-1.5 w-1.5 rounded-full bg-[#30d158]" />
              Apple Hardware Ear
            </span>
            <h3 className="text-[20px] leading-[1.22] font-medium tracking-[-0.022em] text-[#111114] sm:text-[23px]">
              Tailored to your bezel — or external display
            </h3>
            <p className="text-[14px] leading-[1.6] text-[#63636a]">
              Choose pure rimless OLED black, frosted Glass, or Smoked tint. Adjust width, hover
              sensitivity, and automatic Floating Pill mode whenever you plug into a studio display.
            </p>
            <ul className="space-y-1.5 pt-1 text-[13px] text-[#63636a]">
              <li>• Concave top-flare ears match MacBook hardware</li>
              <li>• Rimless by default for a seamless bezel look</li>
              <li>• Multi-display aware with Follow Cursor support</li>
            </ul>
          </div>
        </motion.div>

        {/* Dividerless Interactive Sources & Pressable Keycaps Strip */}
        <div className="grid gap-10 pt-4 md:grid-cols-12 md:gap-12">
          <div className="space-y-4 md:col-span-5">
            <p className="text-[12px] font-semibold tracking-[0.04em] text-[#8e8e93] uppercase">
              Works with your sources
            </p>
            <div className="flex flex-wrap gap-2">
              {SOURCES.map((source) => {
                const Icon = source.icon;
                const active = activeSource === source.id;
                return (
                  <motion.button
                    key={source.id}
                    type="button"
                    whileHover={prefersReducedMotion ? undefined : { y: -1.5 }}
                    whileTap={prefersReducedMotion ? undefined : { scale: 0.97 }}
                    onClick={() => setActiveSource(source.id)}
                    className={`inline-flex items-center gap-2 rounded-full px-3.5 py-2 text-[13px] font-medium transition-all ${
                      active
                        ? "tactile-cta"
                        : "tactile-chip text-[#111114]"
                    }`}
                  >
                    <Icon className="h-3.5 w-3.5" strokeWidth={1.8} />
                    <span>{source.label}</span>
                  </motion.button>
                );
              })}
            </div>
            <p className="min-h-[40px] text-[13.5px] leading-[1.55] text-[#63636a]">
              {currentSourceHint}
            </p>
          </div>

          <div className="space-y-4 md:col-span-7">
            <div className="flex items-center justify-between">
              <div className="flex items-center gap-2 text-[12px] font-semibold tracking-[0.04em] text-[#8e8e93] uppercase">
                <Keyboard className="h-3.5 w-3.5" strokeWidth={1.75} />
                <span>Keyboard-first shortcuts</span>
              </div>
              <span className="text-[11.5px] text-[#8e8e93]">Click any key to test</span>
            </div>

            <div className="grid grid-cols-1 gap-x-8 gap-y-2 sm:grid-cols-2">
              {KEYBOARD_SHORTCUTS.map((sc) => {
                const isPressed = pressedKey === sc.keys;
                return (
                  <button
                    key={sc.keys}
                    type="button"
                    onClick={() => triggerShortcut(sc.keys)}
                    className="group flex items-center justify-between gap-3 rounded-[10px] px-2.5 py-2 text-left transition-colors hover:bg-black/[0.03]"
                  >
                    <span className="text-[13.5px] text-[#63636a] transition-colors group-hover:text-[#111114]">
                      {sc.label}
                    </span>
                    <kbd
                      className={`tactile-keycap tactile-keycap-interactive font-mono-tabular shrink-0 rounded-[6px] px-2 py-0.5 text-[11px] font-semibold text-[#111114] ${
                        isPressed ? "translate-y-[2px] !shadow-none" : ""
                      }`}
                    >
                      {sc.keys}
                    </kbd>
                  </button>
                );
              })}
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}

export function FaqAndClosingSection() {
  const prefersReducedMotion = useReducedMotion();

  return (
    <section id="faq" className="mx-auto max-w-[1040px] px-6 pt-12 pb-20">
      {/* 5B: 2-Column Open FAQ Grid (No Maker Note) */}
      <div className="mb-10 max-w-[520px]">
        <p className="text-[11.5px] font-medium tracking-[0.02em] text-[#8e8e93]">
          Questions
        </p>
        <h2 className="mt-1.5 text-[24px] leading-[1.16] font-medium tracking-[-0.028em] text-[#111114] sm:text-[28px]">
          Everything you need to know.
        </h2>
      </div>

      <div className="grid grid-cols-1 gap-x-12 gap-y-7 md:grid-cols-2">
        {FAQ_ITEMS.map((item) => (
          <div key={item.q} className="space-y-1.5">
            <h3 className="text-[14.5px] font-medium tracking-[-0.015em] text-[#111114]">
              {item.q}
            </h3>
            <p className="text-[13.5px] leading-[1.6] text-[#63636a]">{item.a}</p>
          </div>
        ))}
      </div>

      {/* Pure-Black Closing CTA with subtle atmospheric twilight horizon */}
      <motion.div
        initial={prefersReducedMotion ? false : { opacity: 0, y: 14 }}
        whileInView={{ opacity: 1, y: 0 }}
        viewport={{ once: true, amount: 0.25 }}
        transition={{ duration: 0.45, ease: [0.22, 1, 0.36, 1] }}
        className="relative mt-20 overflow-hidden rounded-[28px] bg-[#050507] px-7 py-14 text-center text-[#ededef] shadow-[0_28px_70px_rgba(0,0,0,0.22)] sm:px-12 sm:py-16"
      >
        <Image
          src="/images/twilight-wallpaper.jpg"
          alt=""
          fill
          sizes="(max-width: 1040px) 100vw, 1040px"
          className="pointer-events-none object-cover opacity-35"
          aria-hidden="true"
        />
        <div
          className="pointer-events-none absolute inset-0 bg-gradient-to-t from-[#050507] via-[#050507]/75 to-[#050507]/50"
          aria-hidden="true"
        />

        <div className="relative z-10 mx-auto flex max-w-[480px] flex-col items-center">
          <div className="mb-4 flex h-3.5 items-end gap-[2.5px]" aria-hidden="true">
            {[0, 1, 2, 3].map((b) => (
              <span key={b} className="eq-bar h-full w-[2.5px] rounded-full bg-[#30d158]" />
            ))}
          </div>

          <h2 className="text-[24px] leading-[1.15] font-medium tracking-[-0.028em] text-white sm:text-[30px]">
            Give your Mac&apos;s notch something worth holding.
          </h2>
          <p className="mt-3 text-[14px] leading-[1.6] text-white/70">
            Free during Public Beta. Native SwiftUI, 100% local library, and zero distractions.
          </p>

          <div className="mt-6 flex flex-wrap items-center justify-center gap-3">
            <Link
              href="/download"
              className="inline-flex h-10 items-center gap-2 rounded-full bg-white px-5 text-[13px] font-medium text-[#050507] shadow-[0_6px_22px_rgba(255,255,255,0.18)] transition-transform hover:scale-[1.02] active:scale-[0.98]"
            >
              <Download className="h-3.5 w-3.5" strokeWidth={1.75} />
              <span>Download NotchThing</span>
            </Link>
          </div>

          <p className="mt-3.5 text-[11.5px] text-white/50">
            macOS 14.2+ (Sonoma or newer) · Apple Silicon
          </p>
        </div>
      </motion.div>
    </section>
  );
}
