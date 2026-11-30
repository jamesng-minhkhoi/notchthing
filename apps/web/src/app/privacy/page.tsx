import type { Metadata } from "next";
import Link from "next/link";
import { ArrowLeft } from "lucide-react";

export const metadata: Metadata = {
  title: "Privacy",
  description: "NotchThing is 100% local-first with zero accounts and zero telemetry.",
};

export default function PrivacyPage() {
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
        Privacy
      </h1>
      <p className="mt-1.5 text-[14px] text-[#63636a]">
        Short, plain-English privacy commitments for NotchThing.
      </p>

      <div className="tactile-card mt-10 space-y-6 rounded-[20px] p-6 text-[14.5px] leading-[1.65] text-[#63636a] sm:p-8">
        <section className="space-y-1.5">
          <h2 className="text-[16px] font-semibold text-[#111114]">100% Local Music Library</h2>
          <p>
            Every link, folder, and local audio reference you stash in NotchThing is stored locally
            on your Mac in a plain JSON file inside Application Support. NotchThing has no user
            accounts, no cloud database, and never uploads your library.
          </p>
        </section>

        <section className="space-y-1.5">
          <h2 className="text-[16px] font-semibold text-[#111114]">
            Zero Invasive macOS Permissions
          </h2>
          <p>
            NotchThing never requests Screen Recording, Microphone, or System Audio Capture
            permissions. Network requests are made strictly to resolve track metadata or stream the
            YouTube, Spotify, or SoundCloud links you explicitly choose to stash and play.
          </p>
        </section>

        <section className="space-y-1.5">
          <h2 className="text-[16px] font-semibold text-[#111114]">Website Analytics</h2>
          <p>
            This marketing website uses privacy-friendly Vercel Analytics (aggregate page views,
            zero cross-site cookies, zero personal data). The macOS app itself contains zero
            analytics or tracking SDKs.
          </p>
        </section>
      </div>
    </div>
  );
}
