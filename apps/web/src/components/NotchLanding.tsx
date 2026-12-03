"use client";

import { useState } from "react";
import Link from "next/link";
import Image from "next/image";
import { LATEST_VERSION } from "@/lib/constants";
import { AppleLogo } from "./BrandIcons";
import { NotchHudStage, type HudTab } from "./NotchHudStage";
import { LandingSections } from "./LandingSections";

const TAB_CYCLE: HudTab[] = ["overview", "music", "focus", "agents", "custom"];

export function NotchLanding({ latestVersion = LATEST_VERSION }: { latestVersion?: string } = {}) {
  const [activeTab, setActiveTab] = useState<HudTab>("overview");

  const cycleTab = () => {
    setActiveTab((prev) => TAB_CYCLE[(TAB_CYCLE.indexOf(prev) + 1) % TAB_CYCLE.length]);
  };

  return (
    <div className="relative overflow-x-clip bg-[#f5f5f5]">
      {/* Curated Daylight Yosemite Backdrop fading cleanly into #f5f5f5 */}
      <div
        aria-hidden="true"
        className="pointer-events-none absolute inset-x-0 top-0 h-[640px] bg-cover bg-[center_26%]"
        style={{
          backgroundImage: "url('/hero-daylight.jpg')",
          WebkitMaskImage:
            "linear-gradient(to bottom, rgba(0,0,0,0.94) 0%, rgba(0,0,0,0.75) 42%, rgba(0,0,0,0.22) 78%, rgba(0,0,0,0) 100%)",
          maskImage:
            "linear-gradient(to bottom, rgba(0,0,0,0.94) 0%, rgba(0,0,0,0.75) 42%, rgba(0,0,0,0.22) 78%, rgba(0,0,0,0) 100%)",
        }}
      >
        <div
          className="absolute inset-0"
          style={{
            background:
              "linear-gradient(to bottom, rgba(245,245,245,0.22) 0%, rgba(245,245,245,0.54) 50%, rgba(245,245,245,0.94) 90%, rgba(245,245,245,1) 100%)",
          }}
        />
      </div>

      {/* Split Hero + Interactive 1:1 MacBook Notch HUD */}
      <section className="relative z-10 mx-auto grid max-w-[1200px] grid-cols-1 items-center gap-7 px-5 pt-8 pb-12 sm:px-7 md:grid-cols-[minmax(0,1fr)_minmax(0,1.72fr)] md:gap-8.5 md:pt-11 md:pb-14">
        <div className="min-w-0">
          <div className="flex items-center gap-3">
            <button
              type="button"
              onClick={cycleTab}
              title="Click to cycle NotchThing HUD views"
              className="apple-press h-15 w-15 cursor-pointer overflow-hidden rounded-[15px] shadow-[0_12px_28px_rgba(0,0,0,0.18)] ring-1 ring-black/[0.06]"
            >
              <Image
                src="/app-icon.svg"
                alt="NotchThing"
                width={60}
                height={60}
                priority
                className="h-full w-full object-cover"
              />
            </button>
            <span className="inline-flex items-center rounded-full bg-white/75 px-3 py-1.5 text-[12px] font-semibold tracking-[-0.015em] text-[#525252] backdrop-blur-md">
              Open source · Plug in anything
            </span>
          </div>

          <h1 className="mt-5 text-[38px] leading-[1.05] font-extrabold tracking-[-1.6px] text-[#171717] sm:text-[50px] sm:tracking-[-2px]">
            Turn your
            <br />
            Mac&apos;s notch
            <br />
            into anything.
          </h1>

          <p className="mt-4 max-w-[380px] text-[15px] leading-[1.58] font-normal tracking-[-0.015em] text-[#525252]">
            Start with 7 default plugins — or install community widgets, write 30 lines of JS, or
            ask AI to build one for you. Never locked to someone else&apos;s feature list.
          </p>

          <div className="mt-6.5 flex flex-wrap gap-2.5">
            <Link
              href="/download"
              className="apple-press inline-flex items-center gap-2 rounded-[12px] px-5 py-2.5 text-[14px] font-semibold tracking-[-0.015em] text-white shadow-[0_4px_14px_rgba(0,0,0,0.16)]"
              style={{ background: "linear-gradient(180deg, #2a2a2a 0%, #0a0a0a 100%)" }}
            >
              <AppleLogo className="h-4 w-3.5" />
              <span>Download for Mac</span>
            </Link>

            <Link
              href="/plugins"
              className="apple-press inline-flex items-center gap-1.5 rounded-[12px] bg-white/85 px-4.5 py-2.5 text-[14px] font-semibold tracking-[-0.015em] text-[#171717] backdrop-blur-md hover:bg-white"
            >
              Browse Plugins &amp; SDK
            </Link>
          </div>

          <p className="mt-3.5 text-[12.5px] font-normal tracking-[-0.01em] text-[#525252]">
            v{latestVersion} · Free &amp; Open Source (AGPLv3) · Apple-Notarized · macOS 14.2+
          </p>
        </div>

        <NotchHudStage activeTab={activeTab} onTabChange={setActiveTab} />
      </section>

      <LandingSections latestVersion={latestVersion} />
    </div>
  );
}
