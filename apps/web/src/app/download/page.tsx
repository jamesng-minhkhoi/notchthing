import type { Metadata } from "next";
import Link from "next/link";
import Image from "next/image";
import { ArrowLeft, Download, ExternalLink, FolderDown, ShieldCheck } from "lucide-react";
import { GITHUB_ISSUES_URL, GITHUB_RELEASES_URL } from "@/lib/constants";
import { getLatestRelease } from "@/lib/release";

export const revalidate = 300;

export const metadata: Metadata = {
  title: "Download",
  description:
    "Download NotchThing Beta for macOS 14.2+ (Apple Silicon). Includes a quick 2-step install guide.",
};

export default async function DownloadPage() {
  const release = await getLatestRelease();

  return (
    <div className="mx-auto max-w-[740px] px-6 py-16 sm:py-24">
      <Link
        href="/"
        className="mb-8 inline-flex min-h-[40px] items-center gap-1.5 text-[13px] font-medium text-[#63636a] transition-colors hover:text-[#111114]"
      >
        <ArrowLeft className="h-3.5 w-3.5" />
        <span>Back to NotchThing</span>
      </Link>

      <div className="tactile-card rounded-[24px] p-7 text-center sm:p-10">
        <div className="mx-auto mb-5 h-20 w-20 overflow-hidden rounded-[20px] shadow-[0_12px_28px_rgba(0,0,0,0.16)] ring-1 ring-black/[0.08]">
          <Image
            src="/app-icon.svg"
            alt="NotchThing macOS App Icon"
            width={80}
            height={80}
            priority
            className="h-full w-full object-cover"
          />
        </div>

        <span className="inline-flex items-center gap-1.5 rounded-full bg-[#30d158]/12 px-3 py-1 text-[11.5px] font-semibold text-[#1c8a38]">
          <span className="h-1.5 w-1.5 rounded-full bg-[#30d158]" />
          v{release.version} · Signed &amp; Apple-Notarized · Free &amp; Open Source
        </span>

        <h1 className="mt-4 text-[26px] leading-[1.15] font-medium tracking-[-0.028em] text-[#111114] sm:text-[32px]">
          Download NotchThing for macOS
        </h1>
        <p className="mx-auto mt-2.5 max-w-[440px] text-[14px] leading-[1.6] text-[#63636a]">
          Native SwiftUI build for macOS 14.2 (Sonoma) and newer on Apple Silicon Macs (M1, M2, M3,
          M4).
        </p>

        <div className="mt-6 flex flex-wrap items-center justify-center gap-2.5">
          <a
            href={release.dmgUrl}
            className="tactile-cta inline-flex h-10 items-center gap-2 rounded-full px-5 text-[13px] font-medium"
          >
            <Download className="h-3.5 w-3.5" strokeWidth={1.75} />
            <span>Download .dmg (Apple Silicon)</span>
          </a>

          <a
            href={GITHUB_RELEASES_URL}
            target="_blank"
            rel="noopener noreferrer"
            className="tactile-ghost inline-flex h-10 items-center gap-1.5 rounded-full px-4.5 text-[13px] font-medium"
          >
            <span>All GitHub Releases</span>
            <ExternalLink className="h-3.5 w-3.5 text-[#8e8e93]" />
          </a>
        </div>

        <div className="mx-auto mt-5 max-w-[460px] rounded-[12px] bg-[#111114]/[0.04] px-3.5 py-2.5 text-left ring-1 ring-black/[0.06]">
          <div className="text-[10.5px] font-medium text-[#8e8e93]">Or install with Homebrew</div>
          <code className="mt-0.5 block overflow-x-auto whitespace-nowrap font-mono-tabular text-[12px] text-[#111114] select-all">
            brew install --cask jamesng-minhkhoi/tap/notchthing
          </code>
        </div>
      </div>

      {/* 2-Step Beta Install Guide */}
      <div className="mt-8 grid gap-4 sm:grid-cols-2">
        <div className="tactile-card rounded-[18px] p-6">
          <div className="mb-3 flex items-center gap-2.5">
            <span className="tactile-inset inline-flex h-8 w-8 items-center justify-center rounded-[9px] text-[#111114]">
              <FolderDown className="h-4 w-4" strokeWidth={1.75} />
            </span>
            <span className="font-mono-tabular text-[11.5px] font-semibold text-[#8e8e93]">
              STEP 01
            </span>
          </div>
          <h2 className="text-[16px] font-semibold tracking-[-0.015em] text-[#111114]">
            Drag into Applications
          </h2>
          <p className="mt-1.5 text-[13.5px] leading-[1.58] text-[#63636a]">
            Open the downloaded <code className="font-mono-tabular text-[12px]">.dmg</code> file
            and drag <strong>NotchThing.app</strong> into your <strong>Applications</strong> folder.
          </p>
        </div>

        <div className="tactile-card rounded-[18px] p-6">
          <div className="mb-3 flex items-center gap-2.5">
            <span className="tactile-inset inline-flex h-8 w-8 items-center justify-center rounded-[9px] text-[#111114]">
              <ShieldCheck className="h-4 w-4 text-[#1c8a38]" strokeWidth={1.75} />
            </span>
            <span className="font-mono-tabular text-[11.5px] font-semibold text-[#8e8e93]">
              STEP 02
            </span>
          </div>
          <h2 className="text-[16px] font-medium tracking-[-0.015em] text-[#111114]">
            Open &amp; press ⌥N
          </h2>
          <p className="mt-1.5 text-[13.5px] leading-[1.58] text-[#63636a]">
            Launch <strong>NotchThing</strong> from Applications. It is signed and notarized with
            an Apple Developer ID, so macOS opens it with zero Gatekeeper warnings.
          </p>
        </div>
      </div>

      <p className="mt-8 text-center text-[13px] text-[#8e8e93]">
        <a
          href={release.releaseUrl}
          target="_blank"
          rel="noopener noreferrer"
          className="font-medium text-[#111114] underline decoration-black/20 underline-offset-4 hover:decoration-black/50"
        >
          View v{release.version} release notes
        </a>{" "}
        · Spot a bug or have a feature idea?{" "}
        <a
          href={GITHUB_ISSUES_URL}
          target="_blank"
          rel="noopener noreferrer"
          className="font-medium text-[#111114] underline decoration-black/20 underline-offset-4 hover:decoration-black/50"
        >
          Open an issue on GitHub
        </a>
        .
      </p>
    </div>
  );
}
