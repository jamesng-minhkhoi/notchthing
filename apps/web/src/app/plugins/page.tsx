import type { Metadata } from "next";
import Link from "next/link";
import { ArrowLeft, ExternalLink, Puzzle, ShieldCheck, Terminal } from "lucide-react";

export const metadata: Metadata = {
  title: "Plugins",
  description:
    "Browse the open NotchThing Plugin Registry: modular macOS notch plugins built with @notchthing/sdk.",
};

export const revalidate = 300;

interface RegistryPlugin {
  id: string;
  name: string;
  shortName?: string;
  author: string;
  official?: boolean;
  builtIn?: boolean;
  description: string;
  repo: string;
  latestVersion: string;
  permissions: string[];
  dropTypes?: string[];
}

const REGISTRY_URL =
  "https://raw.githubusercontent.com/jamesng-minhkhoi/notchthing-registry/main/registry.json";
const REGISTRY_REPO_URL = "https://github.com/jamesng-minhkhoi/notchthing-registry";

const FALLBACK_PLUGINS: RegistryPlugin[] = [
  {
    id: "com.notchthing.music",
    name: "Music Stash",
    shortName: "Music",
    author: "notchthing",
    official: true,
    description:
      "Drop YouTube, Spotify, SoundCloud links or local audio files straight into your MacBook notch.",
    repo: "jamesng-minhkhoi/notchthing",
    latestVersion: "2.4.0",
    permissions: ["files"],
    dropTypes: ["drop:url", "drop:audio"],
  },
  {
    id: "com.notchthing.focus-timer",
    name: "Focus Timer",
    shortName: "Focus",
    author: "notchthing",
    official: true,
    description:
      "StandBy Precision Dial & circular OLED Pomodoro ring beside the notch with auto-pause on lid sleep.",
    repo: "jamesng-minhkhoi/notchthing",
    latestVersion: "2.4.0",
    permissions: ["notifications", "mcp"],
  },
  {
    id: "com.notchthing.agent-monitor",
    name: "AI Agents",
    shortName: "Agents",
    author: "notchthing",
    official: true,
    description:
      "Tracks live Antigravity, Claude Code, Codex, OpenCode & Pi sessions plus local account quota & emails.",
    repo: "jamesng-minhkhoi/notchthing",
    latestVersion: "2.2.0",
    permissions: ["mcp", "notifications", "processes", "clipboard"],
  },
  {
    id: "com.notchthing.file-shelf",
    name: "Pocket",
    shortName: "Pocket",
    author: "notchthing",
    official: true,
    description:
      "Unified drag-and-drop & clipboard pocket with 2x2 Visual Mosaic, Stacked Deck, Quick Look, and AirDrop.",
    repo: "jamesng-minhkhoi/notchthing",
    latestVersion: "2.1.0",
    permissions: ["files", "clipboard"],
    dropTypes: ["drop:file", "drop:image", "drop:text", "drop:url"],
  },
  {
    id: "com.notchthing.quick-notes",
    name: "Quick Notes",
    shortName: "Notes",
    author: "notchthing",
    official: true,
    description:
      "Two-way macOS Apple Notes sync in your notch: capture directly to Notes.app and browse recent notes.",
    repo: "jamesng-minhkhoi/notchthing",
    latestVersion: "2.4.0",
    permissions: ["notes", "clipboard"],
    dropTypes: ["drop:text"],
  },
  {
    id: "com.notchthing.world-clock",
    name: "World Clock",
    shortName: "Clock",
    author: "notchthing",
    official: true,
    description:
      "Track teammate time zones with live day/night sun & moon indicators inside Overview.",
    repo: "jamesng-minhkhoi/notchthing",
    latestVersion: "2.4.0",
    permissions: [],
  },
  {
    id: "com.notchthing.habit-tracker",
    name: "Habit Tracker",
    shortName: "Habits",
    author: "notchthing",
    official: true,
    description:
      "HabitKit-inspired daily habit check-ins, streaks, and 26-week heatmaps right in your notch.",
    repo: "jamesng-minhkhoi/notchthing",
    latestVersion: "2.4.0",
    permissions: ["mcp"],
  },
];

async function getRegistryPlugins(): Promise<RegistryPlugin[]> {
  try {
    const res = await fetch(REGISTRY_URL, { next: { revalidate: 300 } });
    if (!res.ok) return FALLBACK_PLUGINS;
    const data = (await res.json()) as { plugins?: RegistryPlugin[] };
    return Array.isArray(data.plugins) && data.plugins.length > 0
      ? data.plugins
      : FALLBACK_PLUGINS;
  } catch {
    return FALLBACK_PLUGINS;
  }
}

export default async function PluginsPage() {
  const plugins = await getRegistryPlugins();

  return (
    <div className="mx-auto max-w-[920px] px-6 py-16 sm:py-20">
      <Link
        href="/"
        className="mb-8 inline-flex items-center gap-1.5 text-[13px] font-medium text-[#63636a] transition-colors hover:text-[#111114]"
      >
        <ArrowLeft className="h-3.5 w-3.5" />
        <span>Back to NotchThing</span>
      </Link>

      <div className="flex flex-wrap items-end justify-between gap-4">
        <div className="max-w-[560px]">
          <p className="text-[11.5px] font-medium tracking-[0.02em] text-[#8e8e93]">
            Open Plugin Registry
          </p>
          <h1 className="mt-1.5 text-[28px] leading-[1.15] font-medium tracking-[-0.03em] text-[#111114] sm:text-[34px]">
            Choose what lives in your Mac&apos;s notch.
          </h1>
          <p className="mt-2.5 text-[14px] leading-[1.6] text-[#63636a]">
            Every NotchThing plugin is declarative TypeScript running inside macOS{" "}
            <code className="font-mono-tabular text-[12.5px] text-[#111114]">JavaScriptCore</code>{" "}
            with explicit capability permissions and zero overhead when disabled.
          </p>
        </div>

        <a
          href={REGISTRY_REPO_URL}
          target="_blank"
          rel="noopener noreferrer"
          className="tactile-ghost inline-flex h-9 items-center gap-1.5 rounded-full px-4 text-[12.5px] font-medium"
        >
          <span>Submit a Plugin PR</span>
          <ExternalLink className="h-3.5 w-3.5 text-[#8e8e93]" />
        </a>
      </div>

      {/* Live Registry Grid */}
      <div className="mt-10 grid grid-cols-1 gap-4 sm:grid-cols-2">
        {plugins.map((plugin) => (
          <article
            key={plugin.id}
            className="tactile-card flex flex-col justify-between rounded-[18px] p-5"
          >
            <div>
              <div className="flex items-start justify-between gap-3">
                <div>
                  <div className="flex items-center gap-2">
                    <h2 className="text-[15.5px] font-medium tracking-[-0.015em] text-[#111114]">
                      {plugin.name}
                    </h2>
                    {plugin.official && (
                      <span className="inline-flex items-center gap-1 rounded-full bg-[#30d158]/12 px-2 py-0.5 text-[10px] font-medium text-[#1c8a38]">
                        <ShieldCheck className="h-3 w-3" />
                        Official
                      </span>
                    )}
                  </div>
                  <p className="font-mono-tabular mt-0.5 text-[11px] text-[#8e8e93]">
                    @{plugin.author} · v{plugin.latestVersion}
                  </p>
                </div>

                <a
                  href={`notchthing://install/${plugin.id}`}
                  title="Opens NotchThing and displays the Permission Approval Sheet"
                  className="tactile-cta inline-flex h-7 items-center gap-1 rounded-full px-3 text-[11.5px] font-medium"
                >
                  <Puzzle className="h-3 w-3" />
                  <span>Install</span>
                </a>
              </div>

              <p className="mt-3 text-[13.5px] leading-[1.58] text-[#63636a]">
                {plugin.description}
              </p>
            </div>

            <div className="mt-4 flex flex-wrap items-center gap-1.5 pt-2">
              {plugin.permissions.map((perm) => (
                <span
                  key={perm}
                  className="font-mono-tabular rounded-[6px] bg-black/[0.04] px-2 py-0.5 text-[10.5px] text-[#63636a]"
                >
                  {perm}
                </span>
              ))}
              {plugin.dropTypes?.map((dt) => (
                <span
                  key={dt}
                  className="font-mono-tabular rounded-[6px] bg-black/[0.04] px-2 py-0.5 text-[10.5px] text-[#63636a]"
                >
                  {dt}
                </span>
              ))}
            </div>
          </article>
        ))}
      </div>

      {/* Developer SDK Callout */}
      <div className="mt-14 rounded-[22px] bg-[#050507] p-7 text-[#ededef] sm:p-9">
        <div className="flex flex-col justify-between gap-6 sm:flex-row sm:items-center">
          <div className="max-w-[520px]">
            <div className="inline-flex items-center gap-1.5 text-[11.5px] font-medium text-[#30d158]">
              <Terminal className="h-3.5 w-3.5" />
              <span>@notchthing/sdk v2.1 · Browser Simulator &amp; Test Harness</span>
            </div>
            <h2 className="mt-2 text-[20px] font-medium tracking-[-0.02em] text-white">
              Build your own notch plugin in TypeScript.
            </h2>
            <p className="mt-1.5 text-[13.5px] leading-[1.6] text-white/70">
              No Xcode required. Preview live with{" "}
              <code className="font-mono-tabular text-white">notchthing dev --preview</code>, unit
              test in CI, and return native SwiftUI primitives or Local MCP tools.
            </p>
          </div>

          <Link
            href="/docs"
            className="inline-flex h-10 shrink-0 items-center gap-2 rounded-full bg-white px-5 text-[13px] font-medium text-[#050507] transition-transform hover:scale-[1.02]"
          >
            <span>Read Developer Docs</span>
            <ExternalLink className="h-3.5 w-3.5" />
          </Link>
        </div>
      </div>
    </div>
  );
}
