import type { Metadata } from "next";
import { STYLES_ON_SALE } from "@/lib/constants";
import { IndexPane, type IndexPaneItem } from "@/components/ui/IndexPane";
import { SceneCard } from "@/components/ui/SceneCard";
import { NeverAskedPills, PrivacyDetail, PrivacyIcon, PrivacyTouchBody, type PrivacyGlyph } from "@/components/privacy/PrivacyPane";

export const metadata: Metadata = {
  title: "Privacy",
  description: "Your stuff stays on your Mac. A plain-language view of what goes online.",
};

type PrivacyEntry = { id: string; label: string; group: string; icon: PrivacyGlyph; text: string; host?: string };

const STAYS = "Stays on your Mac";
const ONLINE = "Goes online only for";

const entries: PrivacyEntry[] = [
  { id: "library", label: "Your music library", group: STAYS, icon: "music", text: "A plain JSON file in Application Support. Nothing is uploaded." },
  { id: "pocket", label: "Pocket", group: STAYS, icon: "pocket", text: "Keeps paths to the files you drop. The files stay where they are." },
  { id: "notes", label: "Notes", group: STAYS, icon: "notes", text: "Read and written through Apple Notes on your Mac." },
  { id: "secrets", label: "Plugin secrets", group: STAYS, icon: "key", text: "Stored in the macOS Keychain." },
  { id: "music-links", label: "Music links you add", group: ONLINE, icon: "music", host: "YouTube · Spotify · SoundCloud", text: "Fetches title and artwork, and plays the link, only for links you add." },
  { id: "github", label: "GitHub", group: ONLINE, icon: "sync", host: "github.com", text: "Checks for updates, reads the plugin list, and downloads plugins you install." },
  { id: "feeds", label: "Feeds and .zip links", group: ONLINE, icon: "zip", host: "any https host", text: "Only when you paste one and install from it." },
  { id: "approved-plugins", label: "Plugins you approve", group: ONLINE, icon: "plugins", host: "allowedDomains", text: "Their declared domains, after you approve the network permission. Images they show can load from any https host." },
  ...(STYLES_ON_SALE ? [
    { id: "own-styles", label: "Styles you make", group: STAYS, icon: "pocket", text: "Saved in Application Support. Photos are copied without their location or camera details." },
    { id: "license", label: "Styles license", group: ONLINE, icon: "key", host: "api.polar.sh", text: "Only if you bought Styles: sends your key when you unlock, at launch, and when you remove it. Your Mac’s name is never sent." },
  ] satisfies PrivacyEntry[] : []),
];

const privacyItems: IndexPaneItem[] = entries.map((entry) => ({
  id: entry.id,
  label: entry.label,
  group: entry.group,
  icon: <PrivacyIcon name={entry.icon} />,
  content: <PrivacyDetail icon={entry.icon} title={entry.label} text={entry.text} host={entry.host} />,
  touchContent: <PrivacyTouchBody text={entry.text} host={entry.host} />,
}));

export default function PrivacyPage() {
  return <main className="mx-auto max-w-[820px] px-4 pb-[92px] pt-16 sm:px-6 sm:pt-16">
    <h1 className="mb-5 text-[28px] font-normal leading-[1.2] tracking-[-.015em] text-[var(--ink)] sm:text-[32px]">Privacy</h1>
    <p className="mb-7 text-[15px] leading-[1.65] text-[var(--body)]"><span className="text-[var(--ink)]">Your stuff stays on your Mac.</span> No accounts, no cloud database, no analytics in the app, and it never asks for these:</p>
    <SceneCard src="/scenes/tide.jpg" className="h-[190px] px-3 sm:h-[200px] sm:px-4">
      <NeverAskedPills />
    </SceneCard>
    <section className="mt-14">
      <h2 className="mb-4 text-[19px] font-normal text-[var(--ink)]">Where your data goes</h2>
      <IndexPane items={privacyItems} defaultId="github" title="Where your data goes" paneHeight={190} indexWidth={250} />
    </section>
    <section className="mt-12">
      <h2 className="mb-3 text-[19px] font-normal text-[var(--ink)]">This website</h2>
      <p className="m-0 text-[15px] leading-[1.65] text-[var(--body)]"><span className="text-[var(--ink)]">Vercel Analytics</span> counts page views in aggregate, with no cross-site cookies and no personal data.</p>
      <p className="mt-3 mb-0 text-[15px] leading-[1.65] text-[var(--body)]"><span className="text-[var(--ink)]">Windows waitlist.</span> If you join it on the download page, your email address is stored with Buttondown and used only to tell you about NotchThing for Windows. You confirm it first, and every email has an unsubscribe link.</p>
    </section>
  </main>;
}
