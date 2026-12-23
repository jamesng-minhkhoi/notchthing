import { STYLES_ON_SALE } from "@/lib/constants";
import { Pill } from "@/components/ui/Pill";
import { DownloadAction } from "@/components/ui/DownloadAction";
import { ArrowRight } from "lucide-react";
import { HeroBackdrop, HeroHeadline } from "./HeroArrival";
import { HeroCycle, HeroNotch, HeroWheel } from "./HeroShowcase";
import { HeroBoot } from "./HeroBoot";

export function HomeHero({ version, downloadHref }: { version: string; downloadHref: string }) {
  return (
    <section className="home-hero relative flex min-h-[820px] flex-col bg-[var(--paper)] pt-[68px] pb-4 text-white md:min-h-[900px] md:pt-[74px] md:pb-6">
      <HeroCycle>
      {/* A Mac screen: black bezel, the scene inside, and the HUD hanging from the bezel where the real notch sits. */}
      <div className="mx-auto box-border flex w-full max-w-[1312px] flex-1 flex-col px-2 sm:px-[clamp(12px,4vw,64px)]">
      <div className="flex flex-1 flex-col rounded-[18px] border-[6px] border-black bg-black shadow-[0_0_0_1px_rgba(255,255,255,.08)] sm:rounded-[22px] sm:border-[8px] md:rounded-[26px] md:border-[12px]">
      <div className="relative flex flex-1 flex-col overflow-hidden rounded-[12px] bg-[#1F2660] md:rounded-[14px]">
      <HeroBackdrop src="/scenes/dusk.jpg" position="center 62%" />
      <span className="home-hero-shade absolute inset-0" aria-hidden="true" />
      <HeroBoot />
      <div className="pointer-events-none absolute inset-x-0 top-0 z-30 flex origin-top justify-center max-md:scale-[.8] md:scale-[1.25] [&>*]:pointer-events-auto">
        <HeroNotch />
      </div>
      <div className="relative box-border flex flex-1 flex-col px-[clamp(14px,3.5vw,48px)] pt-[72px]">
        <div className="flex-1" />

        <div className="flex flex-wrap items-end justify-between gap-8 pb-7 md:pb-12">
          <div className="relative flex flex-col gap-7">
            <HeroHeadline
              className="m-0 max-w-[540px] text-[31px] sm:text-[33px] md:max-w-none md:whitespace-nowrap leading-[1.06] font-medium tracking-[-.03em] text-white md:text-[clamp(40px,3.9vw,56px)]"
              first={<>Turn your Mac’s notch<br />into anything.<br /></>}
              second={<>Free and open source.<br />Build your own plugins.</>}
            />
            <div className="flex flex-wrap gap-[10px]">
              <DownloadAction href={downloadHref} />
              <Pill href="/plugins" variant="soft" className="bg-white/[.12] text-white shadow-[inset_0_0_0_1px_rgba(255,255,255,.22)] hover:bg-white/[.18]">Browse plugins</Pill>
            </div>
          </div>

          <aside
            aria-label="What NotchThing does"
            className="relative box-border hidden min-h-[300px] min-w-0 flex-[0_1_380px] flex-col justify-between gap-6 overflow-hidden rounded-2xl bg-[rgba(16,18,15,.42)] p-6 backdrop-blur-[24px] backdrop-saturate-[1.3] md:flex"
          >
            <span className="font-mono-tabular text-xs text-[rgba(236,236,234,.75)]">v{version} · macOS 14.2+</span>
            <p className="m-0 text-[clamp(28px,2.6vw,36px)] leading-[1.15] font-medium tracking-[-.025em] text-[var(--ink)]">
              One notch, for{" "}
              <HeroWheel />
            </p>
            <div className="flex flex-wrap items-center justify-between gap-4">
              <Pill href="/docs">Read the docs<span className="m1-nudge"><ArrowRight aria-hidden="true" size={13} /></span></Pill>
              <span className="font-mono-tabular text-xs text-[rgba(236,236,234,.75)]">{STYLES_ON_SALE ? "Free · optional styles, $9" : "Free · open source · AGPL-3.0"}</span>
            </div>
          </aside>
        </div>
      </div>
      </div>
      </div>
      </div>
      </HeroCycle>
    </section>
  );
}
