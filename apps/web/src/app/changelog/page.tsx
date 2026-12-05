import type { Metadata } from "next";
import { ExternalLink } from "lucide-react";
import { DownloadAction } from "@/components/ui/DownloadAction";
import { CHANGELOG_ENTRIES, GITHUB_RELEASES_URL } from "@/lib/constants";
import { getLatestRelease } from "@/lib/release";

export const metadata: Metadata = {
  title: "Changelog",
  description: "Every release of NotchThing for macOS.",
};

const latestHighlights = [
  "Two-finger trackpad swipe now pages the Overview: cards follow your fingers and settle on the next page, with clickable page dots instead of arrow buttons.",
  "The “Two-finger swipe to skip” setting now really skips tracks on a trackpad swipe in the player.",
  "Steadier heatmap hover, Agents account moved to row 2, new plugin context menus, and a confirm step before deleting a habit.",
];

const recentHighlights: Record<string, readonly string[]> = {
  "v2.4.6": [
    "Added configurable Horizontal Hub Offset and Hover Trigger Zone controls in Settings → Behavior & Displays so you can fine-tune notch/pill positioning and hover sensitivity.",
    "Aligned collapsed and expanded HUD outlines and moved the Equalizer toggle cleanly into Music Stash Options.",
    "Hardened plugin sandbox and Local MCP server, fixed Sparkle 2 appcast evaluation & update reliability, and improved concurrency, audio playback, and HUD stability.",
  ],
  "v2.4.5": [
    "Enabled zero-gatekeeping community plugin installs via notchthing://install/... deep links, drag-and-drop/file picker in Settings, and a permission consent sheet with origin & sandboxed badges.",
    "Adopted macOS Sequoia Silk default transitions across the native Notch HUD and added an optional SDK motion preset (silk | snappy | none) for plugins.",
    "Redesigned the open-platform landing page with an interactive 1:1 MacBook HUD morph showcase, dynamic /plugins loader, and auto-resolving latest GitHub release downloads.",
  ],
  "v2.4.4": [
    "Audited all 6 AI brand icons in Agent Monitor to bare tinted official vectors.",
    "Upgraded Quick Notes with a cleaner Overview card and in-place kinetic button states (Add → Saving → Saved, spinning Sync → checkmark burst, and in-place Copy feedback).",
    "Removed duplicate Copied banner in Agent Monitor Activity view and wired real async Syncing → Synced feedback on Refresh.",
  ],
};

function ReleaseHighlights({ items, light = false }: { items: readonly string[]; light?: boolean }) {
  return <ul className={`m-0 flex list-none flex-col gap-2.5 p-0 text-[14px] leading-[1.5] ${light ? "text-white/90" : "text-[var(--body)]"}`}>{items.map((text) => <li key={text} className="flex gap-3"><span aria-hidden="true" className="mt-[.7em] size-1 shrink-0 rounded-full bg-white/40" /><span>{text}</span></li>)}</ul>;
}

export default async function ChangelogPage() {
  const release = await getLatestRelease();
  const [latest, ...older] = CHANGELOG_ENTRIES;
  const recent = older.slice(0, 3);
  const archived = older.slice(3);

  return (
    <div className="mx-auto max-w-[1440px] px-[clamp(20px,4vw,64px)]">
      <div className="flex flex-col gap-8 pt-10 md:pt-14">
        <div className="flex flex-wrap items-end justify-between gap-5">
          <h1 className="m-0 text-[clamp(32px,3.4vw,48px)] leading-[1.08] font-medium tracking-[-.03em]">Changelog.<br /><span className="text-white/55">Every release of NotchThing for macOS.</span></h1>
          <a href={GITHUB_RELEASES_URL} target="_blank" rel="noopener noreferrer" className="mb-1 hidden items-center gap-2 rounded-full bg-[var(--panel)] px-5 py-3 text-[13px] no-underline hover:bg-[var(--raised)] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--ink)] md:inline-flex">All GitHub releases <ExternalLink aria-hidden="true" size={13} /></a>
        </div>

        <article className="changelog-hero relative flex min-h-[500px] flex-col justify-end overflow-hidden rounded-2xl p-6 sm:p-10 md:min-h-[460px]">
          <div aria-hidden="true" className="absolute left-1/2 top-0 flex h-9 w-[240px] -translate-x-1/2 items-center justify-between rounded-b-2xl bg-black px-4 font-mono-tabular text-xs"><span className="text-[var(--accent)]">▮▮</span>{release.version}</div>
          <div className="relative z-10 flex flex-col gap-3">
            <p className="font-mono-tabular m-0 text-xs text-white/80">v{latest.version} · {latest.date} · latest</p>
            <h2 className="m-0 text-[24px] leading-[1.2] font-medium tracking-[-.02em]">{latest.title}</h2>
            <ReleaseHighlights items={latestHighlights} light />
            <div className="mt-2 flex flex-wrap items-center gap-2.5">
              <DownloadAction href={release.dmgUrl} />
              <a href={GITHUB_RELEASES_URL} target="_blank" rel="noopener noreferrer" className="inline-flex min-h-10 items-center gap-2 rounded-full bg-white/[.12] px-[18px] text-sm font-medium text-white no-underline ring-1 ring-inset ring-white/25 hover:bg-white/[.16] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--ink)]"><ExternalLink aria-hidden="true" size={13} />On GitHub</a>
            </div>
          </div>
        </article>

        <section className="divide-y divide-[var(--rule)] border-y border-[var(--rule)]">
          {recent.map((entry) => <article key={entry.version} className="grid gap-3 py-8 md:grid-cols-[220px_1fr]"><div className="font-mono-tabular text-xs text-[var(--muted)]"><span className="block text-[var(--ink)]">{entry.version}</span>{entry.date}</div><div><h3 className="mb-4 mt-0 text-[18px] leading-[1.3] font-medium">{entry.title}</h3><ReleaseHighlights items={recentHighlights[entry.version] ?? entry.highlights} /></div></article>)}
        </section>

        <section className="pb-6">
          <p className="font-mono-tabular mb-4 text-xs text-[var(--muted)]">earlier releases</p>
          <div className="overflow-hidden rounded-[14px] bg-[var(--panel)]">
            {archived.map((entry, index) => <details key={entry.version} className="group border-b border-[var(--rule)] last:border-0">
              <summary className="flex cursor-pointer list-none items-center gap-3 px-4 py-3.5 focus-visible:outline-2 focus-visible:outline-offset-[-2px] focus-visible:outline-[var(--ink)] [&::-webkit-details-marker]:hidden">
                <span className="font-mono-tabular w-[84px] shrink-0 text-[13px] text-[var(--ink)]">{entry.version}</span>
                <span className="min-w-0 flex-1 text-[14px] leading-[1.4] text-[var(--muted)] line-clamp-2">{entry.title}</span>
                <span aria-hidden="true" className="text-lg text-[var(--muted)] group-open:rotate-45">+</span>
              </summary>
              <div className="px-4 pb-5 pl-[calc(1rem+84px+12px)]"><ReleaseHighlights items={entry.highlights} /></div>
            </details>)}
          </div>
        </section>
      </div>
    </div>
  );
}
