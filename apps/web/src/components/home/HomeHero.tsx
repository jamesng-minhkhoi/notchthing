import { Pill } from "@/components/ui/Pill";
import { DownloadAction } from "@/components/ui/DownloadAction";
import { ArrowRight } from "lucide-react";
import { HeroBackdrop, HeroHeadline } from "./HeroArrival";
import { HeroCycle, HeroNotch, HeroWheel } from "./HeroShowcase";

export function HomeHero({ version, downloadHref }: { version: string; downloadHref: string }) {
  return (
    <section className="home-hero relative flex min-h-[820px] flex-col overflow-hidden bg-[#1F2660] text-white md:min-h-[900px]">
      <HeroBackdrop src="/scenes/dusk.jpg" position="center 62%" />
      <span className="home-hero-shade absolute inset-0" aria-hidden="true" />
      <HeroCycle>
      <div className="relative mx-auto box-border flex w-full max-w-[1312px] flex-1 flex-col px-[clamp(16px,4vw,64px)] pt-[76px] md:pt-[74px]">
        <div className="flex flex-1 items-center justify-center py-10 md:pb-10 md:pt-5">
          <HeroNotch />
        </div>

        <div className="flex flex-wrap items-end justify-between gap-8 pb-7 md:pb-12">
          <div className="relative flex flex-col gap-7">
            <HeroHeadline
              className="m-0 max-w-[540px] text-[33px] md:max-w-none md:whitespace-nowrap leading-[1.06] font-medium tracking-[-.03em] text-white md:text-[clamp(40px,3.9vw,56px)]"
              first={<>Turn your Mac’s notch<br />into anything.<br /></>}
              second={<>Seven plugins to start.<br />Build the rest.</>}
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
              <span className="font-mono-tabular text-xs text-[rgba(236,236,234,.75)]">Free · open source · notarized</span>
            </div>
          </aside>
        </div>
      </div>
      </HeroCycle>
    </section>
  );
}
