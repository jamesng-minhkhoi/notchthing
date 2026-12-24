import type { Metadata } from "next";
import Link from "next/link";
import { IndexPane, type IndexPaneItem } from "@/components/ui/IndexPane";
import { PluginsUniversalBar } from "@/components/PluginsUniversalBar";
import { pluginGlyph } from "@/components/plugins/PluginGlyphs";
import { PluginSourceResults, RegistryPluginPane, RegistryPluginTouchBody } from "@/components/plugins/PluginSourceResults";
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
// Mirrors registry.json in jamesng-minhkhoi/notchthing-registry; shown only when the feed is unreachable.
const FALLBACK_PLUGINS: RegistryPlugin[] = [
  {
    id: "com.notchthing.music",
    name: "Music Stash",
    shortName: "Music",
    author: "notchthing",
    official: true,
    description:
      "Drop YouTube, Spotify, SoundCloud links or local audio straight into your notch.",
    repo: "jamesng-minhkhoi/notchthing",
    latestVersion: "1.0.0",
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
      "NotchOwl-style Pomodoro countdown beside the closed notch with quick +5m and pause controls.",
    repo: "jamesng-minhkhoi/notchthing",
    latestVersion: "1.0.0",
    permissions: ["notifications", "mcp"],
  },
  {
    id: "com.notchthing.agent-monitor",
    name: "AI Agent Monitor",
    shortName: "Agents",
    author: "notchthing",
    official: true,
    description:
      "Auto-detects Antigravity, Claude Code, Codex, Cursor, OpenCode & Pi, with live status, plan, and Claude's 5-hour and weekly limits.",
    repo: "jamesng-minhkhoi/notchthing",
    latestVersion: "2.3.0",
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
      "Two-way macOS Apple Notes sync in your notch — capture directly to Notes.app and browse recent notes.",
    repo: "jamesng-minhkhoi/notchthing",
    latestVersion: "2.0.0",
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
      "Glanceable time zones for remote teams — customize cities and 24-hour format in Settings.",
    repo: "jamesng-minhkhoi/notchthing",
    latestVersion: "1.0.0",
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
    latestVersion: "1.0.0",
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

  const officialPlugins = plugins.filter((plugin) => plugin.official || plugin.builtIn);
  const officialItems: IndexPaneItem[] = officialPlugins.map((plugin) => ({
    id: plugin.id,
    label: plugin.name,
    icon: pluginGlyph(plugin.id),
    content: <RegistryPluginPane plugin={plugin} />,
    touchContent: <RegistryPluginTouchBody plugin={plugin} />,
  }));
  return <main className="mx-auto max-w-[820px] px-4 pb-[92px] pt-16 sm:px-6 sm:pt-16">
    <h1 className="mb-5 text-[28px] font-normal leading-[1.2] tracking-[-.015em] text-[var(--ink)] sm:text-[32px]">Plugins</h1>
    <p className="mb-7 max-w-[820px] text-[15px] leading-[1.65] text-[var(--body)]"><span className="text-[var(--ink)]">Install from the open registry, or from anywhere.</span> Paste a link to check a plugin before you install it.</p>
    <PluginsUniversalBar initialInput={initialInput} hasError={Boolean(repoPreview && !repoPreview.plugin)} />
    <PluginSourceResults
      repo={parsedRepo?.kind === "repo" ? parsedRepo : null}
      repoPreview={repoPreview}
      registry={parsedRegistry?.kind === "registry" ? parsedRegistry : null}
      registryPreview={registryPreview}
    />
    <section className="mt-12">
      <h2 className="mb-4 flex items-center gap-2.5 text-[19px] font-normal text-[var(--ink)]">Official <span className="rounded-md bg-white/[.07] px-2 py-0.5 text-[12.5px] text-[var(--muted)]">{officialPlugins.length}</span></h2>
      <IndexPane items={officialItems} defaultId="com.notchthing.agent-monitor" title="Official plugins" paneHeight={400} indexWidth={260} />
    </section>
    <section className="mt-12">
      <h2 className="mb-4 text-[19px] font-normal leading-[1.3] text-[var(--ink)]">Make your own</h2>
      <p className="m-0 text-[15px] leading-[1.65] text-[var(--body)]">A plugin is a manifest and a script. Start with the <Link className="text-[var(--ink)] underline decoration-[rgba(236,236,234,.35)] underline-offset-[3px]" href="/docs">Docs</Link>.</p>
    </section>
  </main>;
}
