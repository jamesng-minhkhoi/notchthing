import type { Metadata } from "next";
import Link from "next/link";
import { ArrowLeft, ExternalLink, Puzzle, ShieldCheck, Terminal } from "lucide-react";

export const metadata: Metadata = {
  title: "Plugins",
  description:
    "Browse the open NotchThing Plugin Registry — modular macOS notch plugins built with @notchthing/sdk.",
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
    builtIn: true,
    description:
      "Drop YouTube, Spotify, SoundCloud links or local audio files straight into your MacBook notch.",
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
    shortName: "Agent",
    author: "notchthing",
    official: true,
    description:
      "Live progress and completion alerts pushed via Local MCP from Claude Code, Codex, Cursor, or CI.",
    repo: "jamesng-minhkhoi/notchthing",
    latestVersion: "1.0.0",
    permissions: ["mcp", "notifications"],
  },
  {
    id: "com.notchthing.file-shelf",
    name: "File Shelf",
    shortName: "Shelf",
    author: "notchthing",
    official: true,
    description:
      "Drag files, PDFs, or images into the notch to stash temporarily and drag out anywhere.",
    repo: "jamesng-minhkhoi/notchthing",
    latestVersion: "1.0.0",
    permissions: ["files"],
    dropTypes: ["drop:file", "drop:image"],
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

                {plugin.builtIn ? (
                  <span className="rounded-full bg-black/[0.05] px-2.5 py-1 text-[11px] font-medium text-[#63636a]">
                    Built-in
                  </span>
                ) : (
                  <Link
                    href="/download"
                    className="tactile-cta inline-flex h-7 items-center gap-1 rounded-full px-3 text-[11.5px] font-medium"
                  >
                    <Puzzle className="h-3 w-3" />
                    <span>Get in App</span>
                  </Link>
                )}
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
              <span>@notchthing/sdk · Plugin Standard v1.0</span>
            </div>
            <h2 className="mt-2 text-[20px] font-medium tracking-[-0.02em] text-white">
              Build your own notch plugin in TypeScript.
            </h2>
            <p className="mt-1.5 text-[13.5px] leading-[1.6] text-white/70">
              No Xcode required. Return declarative native SwiftUI primitives, claim drag-and-drop
              types, or expose Local MCP tools for Claude Code, Codex, and Cursor.
            </p>
          </div>

          <a
            href="https://github.com/jamesng-minhkhoi/notchthing/blob/main/docs/platform/plugin-standard-spec.md"
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex h-10 shrink-0 items-center gap-2 rounded-full bg-white px-5 text-[13px] font-medium text-[#050507] transition-transform hover:scale-[1.02]"
          >
            <span>Read Plugin Spec</span>
            <ExternalLink className="h-3.5 w-3.5" />
          </a>
        </div>
      </div>
    </div>
  );
}
