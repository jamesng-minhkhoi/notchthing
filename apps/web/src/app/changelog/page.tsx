import type { Metadata } from "next";
import Link from "next/link";
import { ArrowLeft } from "lucide-react";
import { CHANGELOG_ENTRIES } from "@/lib/constants";

export const metadata: Metadata = {
  title: "Changelog",
  description: "Release history and improvements for NotchThing on macOS.",
};

export default function ChangelogPage() {
  return (
    <div className="mx-auto max-w-[740px] px-6 py-16 sm:py-24">
      <Link
        href="/"
        className="mb-8 inline-flex items-center gap-1.5 text-[13px] font-medium text-[#63636a] transition-colors hover:text-[#111114]"
      >
        <ArrowLeft className="h-3.5 w-3.5" />
        <span>Back to NotchThing</span>
      </Link>

      <h1 className="text-[26px] font-medium tracking-[-0.028em] text-[#111114] sm:text-[32px]">
        Changelog
      </h1>
      <p className="mt-1.5 text-[14px] text-[#63636a]">
        Every release, polish pass, and fix shipped to NotchThing for macOS.
      </p>

      <div className="mt-10 space-y-6">
        {CHANGELOG_ENTRIES.map((entry) => (
          <article key={entry.version} className="tactile-card rounded-[20px] p-6 sm:p-8">
            <div className="flex flex-wrap items-center gap-3">
              <span className="inline-flex items-center gap-1.5 rounded-full bg-[#30d158]/12 px-3 py-1 text-[11.5px] font-semibold text-[#1c8a38]">
                <span className="h-1.5 w-1.5 rounded-full bg-[#30d158]" />
                {entry.version}
              </span>
              <span className="font-mono-tabular text-[12px] text-[#8e8e93]">{entry.date}</span>
            </div>

            <h2 className="mt-4 text-[19px] font-semibold tracking-[-0.02em] text-[#111114]">
              {entry.title}
            </h2>

            <ul className="mt-4 space-y-2.5 text-[14px] leading-[1.6] text-[#63636a]">
              {entry.highlights.map((item) => (
                <li key={item} className="flex gap-2.5">
                  <span className="mt-2 h-1.5 w-1.5 shrink-0 rounded-full bg-[#111114]/35" />
                  <span>{item}</span>
                </li>
              ))}
            </ul>
          </article>
        ))}
      </div>
    </div>
  );
}
