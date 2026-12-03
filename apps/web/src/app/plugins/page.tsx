import type { Metadata } from "next";
import Link from "next/link";
import { ArrowLeft, ExternalLink, Puzzle, ShieldCheck, Terminal } from "lucide-react";
import { PluginsUniversalBar } from "@/components/PluginsUniversalBar";
import {
  loadRemoteRegistryFeed,
  loadRemoteRepoPreview,
  parseCommunitySource,
  type RegistryPlugin,
} from "@/lib/community-plugins";

export const metadata: Metadata = {
  title: "Plugins",
  description:
    "Browse the open NotchThing Plugin Registry or load any community plugin from GitHub or a custom registry.json.",
};

export const dynamic = "force-dynamic";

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

function PluginCard({
  plugin,
  installHref,
  originLabel,
}: {
  plugin: RegistryPlugin;
  installHref: string;
  originLabel?: string;
}) {
  return (
    <article className="flex flex-col justify-between rounded-[20px] bg-white p-5">
      <div>
        <div className="flex items-start justify-between gap-3">
          <div>
            <div className="flex flex-wrap items-center gap-2">
              <h2 className="text-[15.5px] font-medium tracking-[-0.015em] text-[#171717]">
                {plugin.name}
              </h2>
              {plugin.official ? (
                <span className="inline-flex items-center gap-1 rounded-full bg-[#30d158]/12 px-2 py-0.5 text-[10px] font-medium text-[#1c8a38]">
                  <ShieldCheck className="h-3 w-3" />
                  Official
                </span>
              ) : (
                <span className="inline-flex items-center rounded-full bg-[#f5f5f5] px-2 py-0.5 text-[10px] font-medium text-[#737373]">
                  {originLabel || plugin.repo}
                </span>
              )}
            </div>
            <p className="font-mono-tabular mt-0.5 text-[11px] text-[#8e8e93]">
              @{plugin.author} · v{plugin.latestVersion}
            </p>
          </div>

          <a
            href={installHref}
            title="Opens NotchThing and displays the Permission Consent Sheet"
            className="apple-press inline-flex h-8 shrink-0 items-center gap-1 rounded-full bg-[#171717] px-3.5 text-[11.5px] font-medium text-white"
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
        {plugin.permissions.length === 0 ? (
          <span className="rounded-[6px] bg-[#f5f5f5] px-2 py-0.5 text-[10.5px] text-[#737373]">
            no permissions
          </span>
        ) : (
          plugin.permissions.map((perm) => (
            <span
              key={perm}
              className="font-mono-tabular rounded-[6px] bg-[#f5f5f5] px-2 py-0.5 text-[10.5px] text-[#63636a]"
            >
              {perm}
            </span>
          ))
        )}
        {plugin.dropTypes?.map((dt) => (
          <span
            key={dt}
            className="font-mono-tabular rounded-[6px] bg-[#f5f5f5] px-2 py-0.5 text-[10.5px] text-[#63636a]"
          >
            {dt}
          </span>
        ))}
      </div>
    </article>
  );
}

export default async function PluginsPage({
  searchParams,
}: {
  searchParams: Promise<{ repo?: string; registry?: string }>;
}) {
  const params = await searchParams;
  const repoParam = params.repo?.trim() ?? "";
  const registryParam = params.registry?.trim() ?? "";
  const parsedRepo = repoParam ? parseCommunitySource(repoParam) : null;
  const parsedRegistry = registryParam ? parseCommunitySource(registryParam) : null;

  const [plugins, repoPreview, registryPreview] = await Promise.all([
    getRegistryPlugins(),
    parsedRepo?.kind === "repo" ? loadRemoteRepoPreview(parsedRepo.slug) : null,
    parsedRegistry?.kind === "registry" ? loadRemoteRegistryFeed(parsedRegistry.feedUrl) : null,
  ]);

  const initialInput =
    parsedRepo?.kind === "repo"
      ? parsedRepo.slug
      : parsedRegistry?.kind === "registry"
        ? parsedRegistry.feedUrl
        : "";

  return (
    <div className="mx-auto max-w-[920px] px-6 py-16 sm:py-20">
      <Link
        href="/"
        className="mb-8 inline-flex items-center gap-1.5 text-[13px] font-medium text-[#63636a] transition-colors hover:text-[#171717]"
      >
        <ArrowLeft className="h-3.5 w-3.5" />
        <span>Back to NotchThing</span>
      </Link>

      <div className="flex flex-wrap items-end justify-between gap-4">
        <div className="max-w-[560px]">
          <p className="text-[11.5px] font-medium tracking-[0.02em] text-[#8e8e93]">
            Open Plugin Ecosystem
          </p>
          <h1 className="mt-1.5 text-[28px] leading-[1.15] font-medium tracking-[-0.03em] text-[#171717] sm:text-[34px]">
            Install from the open registry or anywhere.
          </h1>
          <p className="mt-2.5 text-[14px] leading-[1.6] text-[#63636a]">
            Curated community plugins live below, or paste any GitHub{" "}
            <code className="font-mono-tabular text-[12.5px] text-[#171717]">owner/repo</code>,{" "}
            <code className="font-mono-tabular text-[12.5px] text-[#171717]">.zip</code> release, or
            custom <code className="font-mono-tabular text-[12.5px] text-[#171717]">registry.json</code>.
          </p>
        </div>

        <a
          href={REGISTRY_REPO_URL}
          target="_blank"
          rel="noopener noreferrer"
          className="inline-flex h-9 items-center gap-1.5 rounded-full bg-white px-4 text-[12.5px] font-medium text-[#171717] transition-transform hover:scale-[1.01]"
        >
          <span>Submit a Plugin PR</span>
          <ExternalLink className="h-3.5 w-3.5 text-[#8e8e93]" />
        </a>
      </div>

      <PluginsUniversalBar
        initialInput={initialInput}
        hasActiveSource={Boolean(parsedRepo || parsedRegistry)}
      />

      {parsedRepo?.kind === "repo" && repoPreview && (
        <section className="mt-8 space-y-3">
          <div className="flex items-center justify-between">
            <p className="text-[11.5px] font-medium text-[#737373]">
              Loaded from GitHub · {parsedRepo.slug}
            </p>
            <a
              href={`https://github.com/${parsedRepo.slug}`}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex items-center gap-1 text-[12px] font-medium text-[#737373] hover:text-[#171717]"
            >
              <span>View Repo</span>
              <ExternalLink className="h-3 w-3" />
            </a>
          </div>

          {repoPreview.plugin ? (
            <PluginCard
              plugin={repoPreview.plugin}
              installHref={parsedRepo.deepLink}
              originLabel={parsedRepo.slug}
            />
          ) : (
            <div className="flex flex-wrap items-center justify-between gap-4 rounded-[20px] bg-white p-5">
              <div className="max-w-[560px]">
                <p className="text-[14px] font-medium text-[#171717]">{parsedRepo.slug}</p>
                <p className="mt-1 text-[13px] text-[#737373]">{repoPreview.error}</p>
              </div>
              <a
                href={parsedRepo.deepLink}
                className="apple-press inline-flex h-8 items-center gap-1.5 rounded-full bg-[#171717] px-4 text-[12px] font-medium text-white"
              >
                <Puzzle className="h-3 w-3" />
                <span>Install via NotchThing</span>
              </a>
            </div>
          )}
        </section>
      )}

      {parsedRegistry?.kind === "registry" && registryPreview && (
        <section className="mt-8 space-y-3">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <p className="text-[11.5px] font-medium text-[#737373]">
              3rd-Party Registry · {parsedRegistry.host}
            </p>
            <a
              href={parsedRegistry.deepLink}
              className="apple-press inline-flex h-7 items-center gap-1 rounded-full bg-[#171717] px-3 text-[11px] font-medium text-white"
            >
              <span>Add Feed in NotchThing</span>
            </a>
          </div>

          {registryPreview.error ? (
            <div className="rounded-[20px] bg-white p-5 text-[13px] text-[#737373]">
              {registryPreview.error}
            </div>
          ) : (
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
              {registryPreview.plugins.map((plugin) => (
                <PluginCard
                  key={plugin.id}
                  plugin={plugin}
                  installHref={`notchthing://install?registry=${encodeURIComponent(parsedRegistry.feedUrl)}&id=${encodeURIComponent(plugin.id)}`}
                  originLabel={parsedRegistry.host}
                />
              ))}
            </div>
          )}
        </section>
      )}

      {/* Curated Registry Grid */}
      <div className="mt-10 grid grid-cols-1 gap-4 sm:grid-cols-2">
        {plugins.map((plugin) => (
          <PluginCard
            key={plugin.id}
            plugin={plugin}
            installHref={`notchthing://install/${plugin.id}`}
          />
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
              Zero gatekeeping. Publish anywhere.
            </h2>
            <p className="mt-1.5 text-[13.5px] leading-[1.6] text-white/70">
              Preview live with{" "}
              <code className="font-mono-tabular text-white">notchthing dev --preview</code>, host
              on GitHub Releases or your own{" "}
              <code className="font-mono-tabular text-white">registry.json</code>, or submit to the
              community feed.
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
