import { HomeHero } from "@/components/home/HomeHero";
import { HomeSections } from "@/components/home/HomeSections";
import { getLatestRelease } from "@/lib/release";

export const revalidate = 300;

export default async function HomePage() {
  const release = await getLatestRelease();

  return (
    <>
      <HomeHero version={release.version} downloadHref={release.dmgUrl} />
      <HomeSections />
    </>
  );
}
