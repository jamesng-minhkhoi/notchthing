"use client";

import { useState } from "react";
import Link from "next/link";
import { Music, Plus, Sparkles, Timer } from "lucide-react";
import { AppleLogo, ClaudeGlyph } from "./BrandIcons";

const FAQS = [
  {
    q: "Do I have to know how to code?",
    a: "Not at all. Install NotchThing and pick from the 7 built-in defaults or 1-click community plugins in Settings — zero terminal needed.",
  },
  {
    q: "How is this different from fixed-feature notch apps?",
    a: "Other notch apps ship a fixed set of hardcoded tabs. NotchThing's macOS core never hardcodes widgets — every feature is a swappable, sandboxed plugin.",
  },
  {
    q: "Does it work on Macs without a notch or external monitors?",
    a: "Yes. On non-notch Macs or external monitors, NotchThing switches seamlessly into a Floating Pill pinned left, center, or right.",
  },
  {
    q: "Is it safe for work Macs and battery life?",
    a: "Signed, Apple-notarized, and open source (AGPLv3). Zero Screen Recording prompts, zero telemetry, and disabled plugins consume 0% CPU.",
  },
];

export function LandingSections({ latestVersion }: { latestVersion: string }) {
  const [musicOn, setMusicOn] = useState(true);
  const [habitsOn, setHabitsOn] = useState(false);
  const [aiRowOpen, setAiRowOpen] = useState(false);
  const [openFaq, setOpenFaq] = useState<number>(0);

  return (
    <section id="features" className="relative z-10 mx-auto max-w-[1160px] px-5 pt-4 sm:px-7">
      {/* Section Heading */}
      <div className="mb-6 max-w-[620px]">
        <h2 className="text-[28px] leading-[1.08] font-extrabold tracking-[-1.2px] text-[#171717] sm:text-[34px] sm:tracking-[-1.5px]">
          Defaults to start with.
          <br />
          An open notch platform to make yours.
        </h2>
        <p className="mt-3 text-[14.5px] leading-[1.58] font-normal tracking-[-0.015em] text-[#525252]">
          We ship 7 optional plugins out of the box — turn any off, install from the open
          registry, or build your own in minutes.
        </p>
      </div>

      {/* 8 Illustrated Tiles (Borderless Restraint) */}
      <div className="grid grid-cols-1 gap-3.5 sm:grid-cols-2 lg:grid-cols-4">
        {/* 1. Optional Defaults */}
        <div className="clean-card rounded-[24px] px-5.5 py-6.5 text-center">
          <div className="mb-4 flex h-[92px] items-center justify-center">
            <div className="flex w-[156px] flex-col gap-1.5">
              {[
                { name: "Music", active: musicOn, toggle: () => setMusicOn((v) => !v) },
                { name: "Habits", active: habitsOn, toggle: () => setHabitsOn((v) => !v) },
              ].map((item) => (
                <button
                  key={item.name}
                  type="button"
                  onClick={item.toggle}
                  className="apple-press flex w-full cursor-pointer items-center justify-between rounded-full bg-[#f5f5f5] px-2.5 py-1.5 text-[11px]"
                >
                  <span className={item.active ? "font-semibold text-[#171717]" : "font-medium text-[#737373]"}>
                    {item.name}
                  </span>
                  <span className={`relative h-3.5 w-6 rounded-full transition-colors duration-300 ${item.active ? "bg-[#30d158]" : "bg-[#d4d4d8]"}`}>
                    <span className={`absolute top-0.5 left-0.5 h-2.5 w-2.5 rounded-full bg-white shadow transition-transform duration-300 ${item.active ? "translate-x-2.5" : "translate-x-0"}`} />
                  </span>
                </button>
              ))}
            </div>
          </div>
          <h3 className="mb-1 text-[15px] font-bold tracking-[-0.015em] text-[#171717]">
            Defaults Are Optional
          </h3>
          <p className="text-[13px] leading-[1.5] font-normal tracking-[-0.01em] text-[#525252]">
            Keep only what fits your workflow. Off means 0% CPU.
          </p>
        </div>

        {/* 2. Open Registry */}
        <div className="clean-card rounded-[24px] px-5.5 py-6.5 text-center">
          <div className="mb-4 flex h-[92px] items-center justify-center">
            <div className="flex max-w-[184px] flex-wrap justify-center gap-1.5">
              <span className="rounded-[10px] bg-[#f5f5f5] px-2.5 py-1.5 text-[11px] font-semibold text-[#171717]">
                GitHub PRs
              </span>
              <span className="rounded-[10px] bg-[#f5f5f5] px-2.5 py-1.5 text-[11px] font-semibold text-[#171717]">
                Linear
              </span>
              <span className="rounded-[10px] bg-[#f5f5f5] px-2.5 py-1.5 text-[11px] font-semibold text-[#171717]">
                Deploy CI
              </span>
              <Link
                href="/plugins"
                className="apple-press rounded-[10px] bg-[#30d158]/[0.13] px-2.5 py-1.5 text-[11px] font-semibold text-[#1c8a38]"
              >
                + Install
              </Link>
            </div>
          </div>
          <h3 className="mb-1 text-[15px] font-bold tracking-[-0.015em] text-[#171717]">
            Open Registry
          </h3>
          <p className="text-[13px] leading-[1.5] font-normal tracking-[-0.01em] text-[#525252]">
            Install community plugins in one click, SHA-256 verified.
          </p>
        </div>

        {/* 3. JavaScriptCore SDK */}
        <div className="clean-card rounded-[24px] px-5.5 py-6.5 text-center">
          <div className="mb-4 flex h-[92px] items-center justify-center">
            <div className="font-mono-tabular w-[188px] rounded-[12px] bg-[#141418] px-3 py-2.5 text-left text-[10px] leading-[1.45] text-[#e4e4e7]">
              <span className="text-[#30d158]">definePlugin</span>({"{"}
              <br />
              &nbsp;&nbsp;renderCard: s =&gt; <span className="text-[#ff9f0a]">ui.ring</span>(...)
              <br />
              {"}"})
            </div>
          </div>
          <h3 className="mb-1 text-[15px] font-bold tracking-[-0.015em] text-[#171717]">
            JavaScriptCore SDK
          </h3>
          <p className="text-[13px] leading-[1.5] font-normal tracking-[-0.01em] text-[#525252]">
            Write pure JS/TS and render native SwiftUI — zero Xcode.
          </p>
        </div>

        {/* 4. Ask AI to Build It (Interactive NotchHoverRowView specimen) */}
        <div className="clean-card rounded-[24px] px-5.5 py-6.5 text-center">
          <div className="mb-4 flex h-[92px] items-center justify-center">
            <div className="w-[206px] rounded-[14px] bg-[#050507] p-2 text-left text-[#ededef]">
              <button
                type="button"
                onClick={() => setAiRowOpen((v) => !v)}
                className="group w-full cursor-pointer rounded-[10px] px-2.5 py-1.5 text-left transition-colors duration-300 hover:bg-white/[0.065]"
              >
                <div className="flex items-center justify-between gap-1.5 text-[11px]">
                  <span className="inline-flex items-center gap-1.5 font-semibold">
                    <ClaudeGlyph size={13} />
                    Claude
                  </span>
                  <div className="relative flex h-5 items-center justify-end">
                    <span className="font-mono-tabular text-[10.5px] text-[#8e8e93] transition-all duration-300 group-hover:-translate-x-1 group-hover:opacity-0 group-hover:blur-[2px]">
                      /llms.txt
                    </span>
                    <span className="pointer-events-none absolute right-0 flex items-center gap-1 opacity-0 blur-[3px] transition-all duration-300 group-hover:opacity-100 group-hover:blur-0">
                      <span className="rounded-full bg-white/[0.12] px-1.5 py-0.5 text-[9.5px] font-medium text-white">
                        MCP
                      </span>
                      <span className="rounded-full bg-white/[0.12] px-1.5 py-0.5 text-[9.5px] font-medium text-white">
                        ›
                      </span>
                    </span>
                  </div>
                </div>
                {aiRowOpen && (
                  <div className="font-mono-tabular mt-1.5 border-t border-white/[0.08] pt-1.5 text-[10px] text-[#a1a1aa]">
                    Claude / Codex / Cursor ready
                  </div>
                )}
              </button>
            </div>
          </div>
          <h3 className="mb-1 text-[15px] font-bold tracking-[-0.015em] text-[#171717]">
            Ask AI to Build It
          </h3>
          <p className="text-[13px] leading-[1.5] font-normal tracking-[-0.01em] text-[#525252]">
            Point Claude, Codex, or Cursor at{" "}
            <strong className="font-semibold text-[#171717]">/llms.txt</strong> or Local MCP.
          </p>
        </div>

        {/* 5. Custom Ear Slots */}
        <div className="clean-card group rounded-[24px] px-5.5 py-6.5 text-center">
          <div className="mb-4 flex h-[92px] items-center justify-center">
            <div className="flex w-[174px] items-center justify-between rounded-full bg-black px-3.5 py-1.5 text-[11px] text-white transition-shadow duration-500 group-hover:shadow-[0_0_0_1px_rgba(255,159,10,0.38),0_8px_22px_rgba(255,159,10,0.16)]">
              <span className="inline-flex items-center gap-1.5 font-semibold text-[#ff9f0a]">
                <Timer className="h-3 w-3" strokeWidth={2.2} />
                Focus
              </span>
              <span className="h-[7px] w-[7px] rounded-full border border-white/15 bg-[#1c2438]" />
              <span className="font-mono-tabular relative inline-flex min-w-[40px] justify-end font-semibold text-[#ff9f0a]">
                <span className="transition-all duration-300 group-hover:-translate-x-1 group-hover:opacity-0 group-hover:blur-[2px]">
                  25:00
                </span>
                <span className="absolute right-0 translate-x-1 opacity-0 blur-[2px] transition-all duration-300 group-hover:translate-x-0 group-hover:opacity-100 group-hover:blur-0">
                  24:59
                </span>
              </span>
            </div>
          </div>
          <h3 className="mb-1 text-[15px] font-bold tracking-[-0.015em] text-[#171717]">
            Custom Ear Slots
          </h3>
          <p className="text-[13px] leading-[1.5] font-normal tracking-[-0.01em] text-[#525252]">
            Pin any plugin left or right of the camera cutout.
          </p>
        </div>

        {/* 6. 4-Column Overview */}
        <div className="clean-card rounded-[24px] px-5.5 py-6.5 text-center">
          <div className="mb-4 flex h-[92px] items-center justify-center">
            <div className="grid w-[182px] grid-cols-4 gap-1.5 rounded-[14px] bg-[#050507] p-2.5">
              <div className="apple-press flex h-[46px] items-center justify-center rounded-[8px] bg-[#141418] text-[#30d158] transition-transform hover:scale-105">
                <Music className="h-3 w-3" />
              </div>
              <div className="apple-press font-mono-tabular flex h-[46px] items-center justify-center rounded-[8px] bg-[#141418] text-[11px] font-semibold text-[#ff9f0a] transition-transform hover:scale-105">
                25m
              </div>
              <div className="apple-press flex h-[46px] items-center justify-center rounded-[8px] bg-[#141418] text-[#0a84ff] transition-transform hover:scale-105">
                <Sparkles className="h-3 w-3" />
              </div>
              <div className="apple-press flex h-[46px] items-center justify-center rounded-[8px] bg-[#141418] text-[#ededef] transition-transform hover:scale-105">
                <Plus className="h-3 w-3" />
              </div>
            </div>
          </div>
          <h3 className="mb-1 text-[15px] font-bold tracking-[-0.015em] text-[#171717]">
            4-Column Overview
          </h3>
          <p className="text-[13px] leading-[1.5] font-normal tracking-[-0.01em] text-[#525252]">
            Defaults and your custom widgets live side by side.
          </p>
        </div>

        {/* 7. Smart Drop Router */}
        <div className="clean-card group rounded-[24px] px-5.5 py-6.5 text-center">
          <div className="mb-4 flex h-[92px] items-center justify-center">
            <div className="flex flex-col items-center gap-1.5">
              <span className="rounded-full bg-[#171717] px-2.5 py-1 text-[10.5px] font-semibold text-white transition-all duration-500 group-hover:translate-y-3.5 group-hover:scale-85 group-hover:opacity-0 group-hover:blur-[2px]">
                Shot.png
              </span>
              <div className="relative flex h-[22px] w-[142px] items-center justify-center overflow-hidden rounded-b-[10px] bg-black text-[9.5px] transition-all duration-500 group-hover:w-[158px] group-hover:shadow-[0_6px_18px_rgba(48,209,88,0.2)]">
                <span className="text-[#a1a1aa] transition-all duration-300 group-hover:opacity-0 group-hover:blur-[2px]">
                  Drop onto notch
                </span>
                <span className="absolute font-semibold text-[#30d158] opacity-0 blur-[2px] transition-all delay-75 duration-300 group-hover:opacity-100 group-hover:blur-0">
                  ✓ Routed to plugin
                </span>
              </div>
            </div>
          </div>
          <h3 className="mb-1 text-[15px] font-bold tracking-[-0.015em] text-[#171717]">
            Smart Drop Router
          </h3>
          <p className="text-[13px] leading-[1.5] font-normal tracking-[-0.01em] text-[#525252]">
            Any plugin can handle URLs, files, images, or text drops.
          </p>
        </div>

        {/* 8. Any Display & Local */}
        <div className="clean-card group rounded-[24px] px-5.5 py-6.5 text-center">
          <div className="mb-4 flex h-[92px] items-center justify-center">
            <div className="flex h-[68px] w-[152px] flex-col items-center overflow-hidden rounded-[10px] border border-black/[0.06] bg-[#e8e8ec] px-2 pb-2">
              <div className="font-mono-tabular mt-0 inline-flex items-center gap-1.5 rounded-b-[8px] bg-black px-3 py-0.5 text-[10px] text-white transition-all duration-500 group-hover:mt-2.5 group-hover:rounded-full group-hover:px-3.5 group-hover:py-1">
                <span className="h-1.5 w-1.5 rounded-full bg-[#30d158]" />
                <span>My Plugin</span>
              </div>
            </div>
          </div>
          <h3 className="mb-1 text-[15px] font-bold tracking-[-0.015em] text-[#171717]">
            Any Display &amp; Local
          </h3>
          <p className="text-[13px] leading-[1.5] font-normal tracking-[-0.01em] text-[#525252]">
            Floating Pill on external screens. Zero telemetry or capture prompts.
          </p>
        </div>
      </div>

      {/* Section 3: Dual-Track (Registry vs SDK/AI) */}
      <div id="build-or-install" className="mt-14 grid grid-cols-1 gap-4 md:grid-cols-2">
        <div className="clean-card flex min-w-0 flex-col justify-between rounded-[26px] p-7">
          <div>
            <span className="text-[12px] font-semibold tracking-[-0.01em] text-[#1c8a38]">
              For Everyone
            </span>
            <h3 className="mt-1.5 text-[24px] leading-[1.15] font-extrabold tracking-[-1px] text-[#171717]">
              Install in one click.
            </h3>
            <p className="mt-2.5 text-[14px] leading-[1.6] font-normal tracking-[-0.015em] text-[#525252]">
              Pick from 7 built-in plugins or browse the community registry directly inside
              Settings. Every plugin runs in an isolated sandbox with explicit permissions you can
              toggle anytime.
            </p>
          </div>
          <div className="mt-5 flex flex-wrap items-center justify-between gap-3">
            <div className="flex flex-wrap gap-1.5">
              {["Music Stash", "Pocket", "Quick Notes", "Habits"].map((tag) => (
                <span
                  key={tag}
                  className="rounded-[10px] bg-[#f5f5f5] px-2.5 py-1.5 text-[11px] font-semibold text-[#171717]"
                >
                  {tag}
                </span>
              ))}
            </div>
            <Link
              href="/plugins"
              className="text-[13px] font-semibold tracking-[-0.015em] text-[#171717] transition-opacity hover:opacity-75"
            >
              Explore Registry →
            </Link>
          </div>
        </div>

        <div className="clean-card flex min-w-0 flex-col justify-between rounded-[26px] p-7">
          <div>
            <span className="text-[12px] font-semibold tracking-[-0.01em] text-[#737373]">
              For Builders &amp; AI Agents
            </span>
            <h3 className="mt-1.5 text-[24px] leading-[1.15] font-extrabold tracking-[-1px] text-[#171717]">
              Build or ask AI to build anything.
            </h3>
            <p className="mt-2.5 text-[14px] leading-[1.6] font-normal tracking-[-0.015em] text-[#525252]">
              Scaffold a plugin, preview live in your browser with{" "}
              <strong className="font-semibold text-[#171717]">--preview</strong>, or let Claude
              Code and Codex read{" "}
              <strong className="font-semibold text-[#171717]">/llms.txt</strong> and push live
              status over Local MCP.
            </p>
            <pre className="font-mono-tabular mt-4 overflow-x-auto rounded-[14px] bg-[#141418] px-4 py-3.5 text-[11.5px] leading-[1.55] text-[#e4e4e7]">
              {`npx @notchthing/cli init my-widget\nnpx @notchthing/cli dev ./my-widget --preview`}
            </pre>
          </div>
          <div className="mt-4 flex flex-wrap gap-5 text-[13px] font-semibold tracking-[-0.015em]">
            <Link href="/docs" className="text-[#171717] transition-opacity hover:opacity-75">
              Developer Docs →
            </Link>
            <Link
              href="/llms.txt"
              className="text-[#525252] transition-colors hover:text-[#171717]"
            >
              /llms.txt for AI →
            </Link>
          </div>
        </div>
      </div>

      {/* Section 4: Borderless 2-Column Comparison */}
      <div className="mt-14 grid grid-cols-1 gap-4 md:grid-cols-2">
        <div className="min-w-0 rounded-[26px] border border-black/[0.03] bg-[#ececef] p-7">
          <span className="text-[12px] font-semibold tracking-[-0.01em] text-[#737373]">
            Fixed-Feature Notch Apps
          </span>
          <h3 className="mt-1.5 mb-3.5 text-[20px] font-extrabold tracking-[-0.8px] text-[#3f3f46]">
            Built around someone else&apos;s checklist.
          </h3>
          <ul className="flex flex-col gap-2.5 text-[13.5px] font-normal tracking-[-0.01em] text-[#525252]">
            <li>✕ Hardcoded tabs — wait months for new widgets</li>
            <li>✕ Bundled bloat you can&apos;t cleanly swap out</li>
            <li>✕ Closed source with zero plugin SDK or browser simulator</li>
            <li>✕ No Local MCP bridge or AI-agent status protocol</li>
          </ul>
        </div>

        <div className="clean-card rounded-[26px] p-7">
          <span className="text-[12px] font-semibold tracking-[-0.01em] text-[#1c8a38]">NotchThing (Open Platform)</span>
          <h3 className="mt-1.5 mb-3.5 text-[20px] font-extrabold tracking-[-0.8px] text-[#171717]">Your notch, endlessly extensible.</h3>
          <ul className="flex flex-col gap-2.5 text-[13.5px] font-medium tracking-[-0.01em] text-[#171717]">
            {[
              "Start with 7 optional defaults — disable anything for 0% CPU",
              "1-click Open Registry with SHA-256 verified community plugins",
              "Sandboxed JS/TS SDK + live browser simulator without Xcode",
              "Loopback Local MCP (127.0.0.1:41920) & /llms.txt built in",
            ].map((line) => (
              <li key={line}>
                <span className="mr-1.5 text-[#1c8a38]">✓</span> {line}
              </li>
            ))}
          </ul>
        </div>
      </div>

      {/* Section 5: Clean 1-Row Left FAQ */}
      <div id="faq" className="mt-16 max-w-[720px] scroll-mt-14 text-left">
        <h2 className="text-[28px] font-extrabold tracking-[-1.2px] text-[#171717]">
          Frequently asked questions
        </h2>
        <div className="mt-4.5 flex flex-col gap-2">
          {FAQS.map((item, idx) => {
            const isOpen = openFaq === idx;
            return (
              <button
                key={item.q}
                type="button"
                onClick={() => setOpenFaq(isOpen ? -1 : idx)}
                className="clean-card w-full cursor-pointer rounded-[16px] px-5 py-4 text-left transition-colors hover:bg-[#fafafa]"
              >
                <div className="flex items-center justify-between gap-4 text-[15px] font-bold tracking-[-0.015em] text-[#171717]">
                  <span>{item.q}</span>
                  <span
                    className={`shrink-0 text-[16px] font-normal text-[#737373] transition-transform duration-300 ${
                      isOpen ? "rotate-45 text-[#171717]" : ""
                    }`}
                  >
                    +
                  </span>
                </div>
                {isOpen && (
                  <p className="mt-2 text-[13.5px] leading-[1.58] font-normal tracking-[-0.01em] text-[#525252]">
                    {item.a}
                  </p>
                )}
              </button>
            );
          })}
        </div>
      </div>

      {/* Section 6: Full-Bleed Image Closing CTA */}
      <div
        className="relative my-16 overflow-hidden rounded-[28px] bg-cover bg-[center_72%] px-6 py-20 text-center text-white"
        style={{ backgroundImage: "url('/hero-daylight.jpg')" }}
      >
        <div
          aria-hidden="true"
          className="absolute inset-0"
          style={{
            background: "linear-gradient(180deg, rgba(10,12,16,0.34) 0%, rgba(10,12,16,0.58) 100%)",
          }}
        />
        <div className="relative z-10">
          <h2
            className="text-[32px] leading-[1.08] font-extrabold tracking-[-1.5px] text-white sm:text-[36px]"
            style={{ textShadow: "0 2px 16px rgba(0,0,0,0.25)" }}
          >
            Your notch, unlimited.
          </h2>
          <p className="mx-auto mt-3 mb-6 max-w-[400px] text-[15px] font-normal tracking-[-0.015em] text-white/90">
            Start with 7 optional plugins. Plug in anything else. Free &amp; open source for macOS
            14.2+.
          </p>
          <Link
            href="/download"
            className="apple-press inline-flex items-center gap-2 rounded-full bg-white px-6 py-3 text-[14px] font-semibold tracking-[-0.015em] text-[#111114] shadow-[0_8px_24px_rgba(0,0,0,0.22)] hover:bg-[#f4f4f6]"
          >
            <AppleLogo className="h-4 w-3.5" />
            <span>Download NotchThing v{latestVersion}</span>
          </Link>
        </div>
      </div>
    </section>
  );
}
