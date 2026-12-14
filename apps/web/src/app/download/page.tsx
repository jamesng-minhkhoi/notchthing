import type { Metadata } from "next";
import Link from "next/link";
import { ExternalLink } from "lucide-react";
import { DownloadAction } from "@/components/ui/DownloadAction";
import { CopyButton } from "@/components/ui/CopyButton";
import { WaitlistForm } from "@/components/ui/WaitlistForm";
import { GITHUB_ISSUES_URL, GITHUB_RELEASES_URL } from "@/lib/constants";
import { getLatestRelease } from "@/lib/release";

export const revalidate = 300;

export const metadata: Metadata = {
  title: "Download",
  description: "Download NotchThing for Apple Silicon Macs running macOS 14.2 Sonoma or newer.",
};

const brewCommand = "brew install --cask jamesng-minhkhoi/tap/notchthing";

function NotchVersion({ version }: { version: string }) {
  return <div aria-hidden="true" className="absolute left-1/2 top-0 flex h-9 w-[230px] -translate-x-1/2 items-center justify-between rounded-b-2xl bg-black px-4 font-mono-tabular text-xs text-[var(--ink)]"><span className="text-[var(--accent)]">▮▮</span>{version}</div>;
}

export default async function DownloadPage() {
  const release = await getLatestRelease();

  return (
    <div className="mx-auto max-w-[1440px] px-[clamp(20px,4vw,64px)] pt-2">
      <div className="grid grid-cols-[minmax(0,1fr)] gap-2 lg:min-h-[600px] lg:grid-cols-[minmax(0,1.3fr)_minmax(0,1fr)]">
        <section className="download-hero relative flex min-h-[560px] flex-col justify-end overflow-hidden rounded-2xl p-7 sm:p-10 lg:min-h-[600px]">
          <NotchVersion version={release.version} />
          <div className="relative z-10 flex flex-col items-start gap-6">
            <h1 className="m-0 text-[clamp(34px,4vw,48px)] leading-[1.08] font-medium tracking-[-.03em]">Download NotchThing.<br /><span className="text-white/60">Signed, notarized, free.</span></h1>
            <div className="mb-3 flex flex-wrap items-start gap-2.5">
              <DownloadAction href={release.dmgUrl} label="Download .dmg" />
              <a href={GITHUB_RELEASES_URL} target="_blank" rel="noopener noreferrer" className="inline-flex min-h-10 items-center gap-2 rounded-full bg-white/[.12] px-[18px] text-sm font-medium text-white no-underline ring-1 ring-inset ring-white/25 hover:bg-white/[.16] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--ink)]"><ExternalLink aria-hidden="true" size={13} />All GitHub releases</a>
            </div>
            <p className="font-mono-tabular m-0 text-xs text-white/70">v{release.version} · Apple Silicon · macOS 14.2 Sonoma or newer</p>
          </div>
        </section>

        <section className="flex min-h-[560px] flex-col justify-between gap-10 rounded-2xl bg-[var(--panel)] p-7 sm:p-10 lg:min-h-[600px]" aria-label="Install NotchThing">
          <div>
            <p className="font-mono-tabular mb-2 text-xs text-[var(--muted)]">or install with Homebrew</p>
            <div className="flex items-center justify-between gap-3 rounded-xl bg-black px-4 py-3">
              <code className="font-mono-tabular min-w-0 overflow-x-auto whitespace-nowrap text-xs text-[var(--ink)]">{brewCommand}</code>
              <CopyButton value={brewCommand} iconOnly label="Copy Homebrew command" className="min-h-8 shrink-0 px-2" />
            </div>
          </div>

          <div className="divide-y divide-[var(--rule)] border-y border-[var(--rule)]">
            <article className="grid grid-cols-[24px_1fr] gap-3 py-6"><span className="font-mono-tabular text-xs text-[var(--accent)]">01</span><div><h2 className="m-0 text-[16px] font-medium">Drag into Applications.</h2><p className="mt-1.5 text-[14px] leading-[1.55] text-[var(--muted)]">Open the downloaded .dmg and drag NotchThing.app into your Applications folder.</p></div></article>
            <article className="grid grid-cols-[24px_1fr] gap-3 py-6"><span className="font-mono-tabular text-xs text-[var(--accent)]">02</span><div><h2 className="m-0 text-[16px] font-medium">Open and press ⌥N.</h2><p className="mt-1.5 text-[14px] leading-[1.55] text-[var(--muted)]">Launch NotchThing from Applications. It is signed and notarized, so macOS opens it without warnings.</p></div></article>
          </div>

          <p className="m-0 text-[14px] leading-[1.5] text-[var(--muted)]">Found a bug or have an idea? <a className="text-[var(--ink)] underline underline-offset-4" href={GITHUB_ISSUES_URL} target="_blank" rel="noopener noreferrer">Open an issue on GitHub</a>. <Link className="text-[var(--ink)] underline underline-offset-4" href="/changelog">See what’s new in {release.version}</Link>.</p>
        </section>
      </div>

      <section aria-labelledby="windows-waitlist" className="mt-2 flex flex-wrap items-center justify-between gap-x-10 gap-y-5 rounded-2xl bg-[var(--panel)] p-7 sm:px-10">
        <div className="max-w-[460px]">
          <p className="font-mono-tabular mb-2 text-xs text-[var(--muted)]">Windows waitlist</p>
          <h2 id="windows-waitlist" className="m-0 text-[20px] font-medium tracking-[-.01em]">On Windows?</h2>
          <p className="mt-1.5 mb-0 text-[14px] leading-[1.55] text-[var(--muted)]">NotchThing is Mac-only today. Leave your email and you’ll hear first if a Windows version ships. <Link className="text-[var(--ink)] underline underline-offset-4" href="/privacy">How your email is handled</Link>.</p>
        </div>
        <WaitlistForm />
      </section>
    </div>
  );
}
