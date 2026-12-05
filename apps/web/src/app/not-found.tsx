import type { Metadata } from "next";
import { Search } from "lucide-react";
import { Pill } from "@/components/ui/Pill";

export const metadata: Metadata = {
  title: "Page not found",
  description: "This NotchThing page could not be found.",
};

export default function NotFound() {
  return (
    <div className="mx-auto max-w-[1440px] px-[clamp(20px,4vw,64px)] pt-2">
      <section className="relative flex min-h-[620px] flex-col items-center justify-center gap-7 rounded-2xl bg-[var(--panel)] px-6 pb-16 pt-24 text-center">
        <div aria-hidden="true" className="absolute left-1/2 top-0 flex h-9 w-[280px] -translate-x-1/2 items-center justify-between rounded-b-2xl bg-black px-4 text-xs font-semibold"><span className="flex items-center gap-2"><Search size={13} />Not found</span><span className="font-mono-tabular text-[var(--accent)]">404</span></div>
        <h1 className="m-0 text-[clamp(34px,4vw,48px)] leading-[1.08] font-medium tracking-[-.025em]">This page isn’t here.<br /><span className="text-white/55">Maybe it moved into the notch.</span></h1>
        <p className="m-0 max-w-[680px] text-[15px] leading-[1.55] text-[var(--muted)]">Check the address, or head somewhere that exists.</p>
        <div className="flex flex-wrap justify-center gap-2.5">
          <Pill href="/">Back to home</Pill>
          <Pill href="/plugins" variant="soft">Browse plugins</Pill>
        </div>
      </section>
    </div>
  );
}
