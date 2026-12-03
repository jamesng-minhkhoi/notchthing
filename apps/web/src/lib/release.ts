import {
  DMG_DIRECT_URL,
  GITHUB_URL,
  LATEST_RELEASE_URL,
  LATEST_VERSION,
} from "./constants";

export interface LatestRelease {
  version: string;
  dmgUrl: string;
  releaseUrl: string;
  isLive: boolean;
}

export const RELEASE_REVALIDATE_SECONDS = 300;

const GITHUB_FETCH_TIMEOUT_MS = 4000;
const GITHUB_REPO_SLUG = GITHUB_URL.replace(/^https?:\/\/github\.com\//, "").replace(/\/+$/, "");
const GITHUB_RELEASES_API = `https://api.github.com/repos/${GITHUB_REPO_SLUG}/releases?per_page=5`;

const FALLBACK_RELEASE: LatestRelease = {
  version: LATEST_VERSION,
  dmgUrl: DMG_DIRECT_URL,
  releaseUrl: LATEST_RELEASE_URL,
  isLive: false,
};

interface GitHubAsset {
  name?: string;
  browser_download_url?: string;
}

interface GitHubReleaseResponse {
  tag_name?: string;
  html_url?: string;
  draft?: boolean;
  prerelease?: boolean;
  assets?: GitHubAsset[];
}

function isTrustedGitHubUrl(url: unknown): url is string {
  return typeof url === "string" && url.startsWith("https://github.com/");
}

function selectDmgAssetUrl(assets: GitHubAsset[] | undefined): string | null {
  const dmgAssets = (assets ?? []).filter(
    (asset): asset is Required<GitHubAsset> =>
      typeof asset.name === "string" &&
      asset.name.toLowerCase().endsWith(".dmg") &&
      isTrustedGitHubUrl(asset.browser_download_url),
  );
  const arm64Dmg = dmgAssets.find((asset) => asset.name.toLowerCase().includes("arm64"));
  return (arm64Dmg ?? dmgAssets[0])?.browser_download_url ?? null;
}

/** Fetches the latest published GitHub release that has a .dmg asset, with static fallback. */
export async function getLatestRelease(): Promise<LatestRelease> {
  try {
    const headers: Record<string, string> = {
      Accept: "application/vnd.github+json",
      "User-Agent": "NotchThing-Web",
    };
    if (process.env.GITHUB_TOKEN) {
      headers.Authorization = `Bearer ${process.env.GITHUB_TOKEN}`;
    }

    const res = await fetch(GITHUB_RELEASES_API, {
      headers,
      signal: AbortSignal.timeout(GITHUB_FETCH_TIMEOUT_MS),
      next: { revalidate: RELEASE_REVALIDATE_SECONDS },
    });
    if (!res.ok) return FALLBACK_RELEASE;

    const releases = (await res.json()) as GitHubReleaseResponse[];
    if (!Array.isArray(releases)) return FALLBACK_RELEASE;

    for (const release of releases) {
      if (release.draft || release.prerelease) continue;
      const version = release.tag_name?.trim().replace(/^v/i, "");
      const dmgUrl = selectDmgAssetUrl(release.assets);
      if (!version || !dmgUrl) continue;

      return {
        version,
        dmgUrl,
        releaseUrl: isTrustedGitHubUrl(release.html_url) ? release.html_url : LATEST_RELEASE_URL,
        isLive: true,
      };
    }

    return FALLBACK_RELEASE;
  } catch {
    return FALLBACK_RELEASE;
  }
}
