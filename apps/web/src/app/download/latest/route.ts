import { NextResponse } from "next/server";
import { getLatestRelease, RELEASE_REVALIDATE_SECONDS } from "@/lib/release";

export const dynamic = "force-dynamic";

/** Evergreen redirect to the latest Apple Silicon .dmg release asset. */
export async function GET() {
  const release = await getLatestRelease();
  const cacheControl = release.isLive
    ? `public, s-maxage=${RELEASE_REVALIDATE_SECONDS}, stale-while-revalidate=${RELEASE_REVALIDATE_SECONDS * 2}`
    : "no-store";

  return NextResponse.redirect(release.dmgUrl, {
    status: 302,
    headers: {
      "Cache-Control": cacheControl,
    },
  });
}
