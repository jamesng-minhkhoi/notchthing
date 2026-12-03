import { NotchLanding } from "@/components/NotchLanding";
import { getLatestRelease } from "@/lib/release";

export const revalidate = 300;

export default async function HomePage() {
  const { version } = await getLatestRelease();
  return <NotchLanding latestVersion={version} />;
}
