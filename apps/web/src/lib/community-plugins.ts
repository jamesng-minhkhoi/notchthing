export interface RegistryPlugin {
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

export type ParsedSource =
  | {
      kind: "repo";
      slug: string;
      sharePath: string;
      deepLink: string;
    }
  | {
      kind: "registry";
      feedUrl: string;
      host: string;
      sharePath: string;
      deepLink: string;
    }
  | {
      kind: "zip";
      zipUrl: string;
      host: string;
      deepLink: string;
    };

const REPO_SLUG_RE = /^[a-zA-Z0-9._-]+\/[a-zA-Z0-9._-]+$/;

export function parseCommunitySource(raw: string): ParsedSource | null {
  const input = raw.trim();
  if (!input) return null;

  if (REPO_SLUG_RE.test(input) && !input.includes("://")) {
    const slug = input.replace(/\.git$/i, "");
    return {
      kind: "repo",
      slug,
      sharePath: `/plugins?repo=${encodeURIComponent(slug)}`,
      deepLink: `notchthing://install?repo=${encodeURIComponent(slug)}`,
    };
  }

  try {
    const url = new URL(input);
    if (url.protocol !== "https:") return null;
    const lowerPath = url.pathname.toLowerCase();

    if (url.hostname === "github.com" || url.hostname === "www.github.com") {
      const parts = url.pathname.split("/").filter(Boolean);
      if (parts.length >= 2) {
        const slug = `${parts[0]}/${parts[1].replace(/\.git$/i, "")}`;
        return {
          kind: "repo",
          slug,
          sharePath: `/plugins?repo=${encodeURIComponent(slug)}`,
          deepLink: `notchthing://install?repo=${encodeURIComponent(slug)}`,
        };
      }
      return null;
    }

    if (lowerPath.endsWith(".json")) {
      const feedUrl = url.toString();
      return {
        kind: "registry",
        feedUrl,
        host: url.hostname,
        sharePath: `/plugins?registry=${encodeURIComponent(feedUrl)}`,
        deepLink: `notchthing://registry/add?url=${encodeURIComponent(feedUrl)}`,
      };
    }

    if (lowerPath.endsWith(".zip")) {
      const zipUrl = url.toString();
      return {
        kind: "zip",
        zipUrl,
        host: url.hostname,
        deepLink: `notchthing://install?url=${encodeURIComponent(zipUrl)}`,
      };
    }
  } catch {
    return null;
  }

  return null;
}

export async function loadRemoteRepoPreview(slug: string): Promise<{
  plugin: RegistryPlugin | null;
  error: string | null;
}> {
  if (!REPO_SLUG_RE.test(slug)) {
    return { plugin: null, error: "Invalid GitHub owner/repo slug." };
  }
  for (const branch of ["main", "master"]) {
    try {
      const res = await fetch(
        `https://raw.githubusercontent.com/${slug}/${branch}/manifest.json`,
        { signal: AbortSignal.timeout(4500), cache: "no-store" },
      );
      if (!res.ok) continue;
      const m = (await res.json()) as Partial<{
        id: string;
        name: string;
        shortName: string;
        author: string;
        description: string;
        version: string;
        permissions: string[];
        dropTypes: string[];
      }>;
      if (!m.id || !m.name) continue;
      return {
        plugin: {
          id: m.id,
          name: m.name,
          shortName: m.shortName,
          author: m.author || slug.split("/")[0],
          official: false,
          description: m.description || `Community plugin from ${slug}`,
          repo: slug,
          latestVersion: m.version || "1.0.0",
          permissions: Array.isArray(m.permissions) ? m.permissions : [],
          dropTypes: Array.isArray(m.dropTypes) ? m.dropTypes : undefined,
        },
        error: null,
      };
    } catch {
      // try fallback branch
    }
  }
  return {
    plugin: null,
    error: `Could not read raw manifest.json from ${slug} (you can still install release .zip assets directly in NotchThing).`,
  };
}

export async function loadRemoteRegistryFeed(feedUrl: string): Promise<{
  plugins: RegistryPlugin[];
  host: string;
  error: string | null;
}> {
  try {
    const parsed = new URL(feedUrl);
    if (parsed.protocol !== "https:") {
      return { plugins: [], host: "", error: "Registry URL must use https://." };
    }
    const res = await fetch(parsed.toString(), {
      signal: AbortSignal.timeout(4500),
      cache: "no-store",
    });
    if (!res.ok) {
      return {
        plugins: [],
        host: parsed.hostname,
        error: `Registry returned HTTP ${res.status}.`,
      };
    }
    const data = (await res.json()) as { plugins?: RegistryPlugin[] };
    const plugins = Array.isArray(data.plugins) ? data.plugins : [];
    return {
      plugins,
      host: parsed.hostname,
      error: plugins.length === 0 ? "Registry feed contains zero plugins." : null,
    };
  } catch {
    return {
      plugins: [],
      host: "",
      error: "Could not reach registry.json feed.",
    };
  }
}
