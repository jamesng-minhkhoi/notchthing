import Image from "next/image";
import { Pill } from "@/components/ui/Pill";
import { STYLES_CHECKOUT_URL, STYLES_ON_SALE } from "@/lib/constants";

// Real renders of the app, not mockups: apps/macos/Tests/NotchThingTests/ZZHUDRenderTests.swift.
const groups = [
  { image: "porcelain", title: "Materials", names: "Porcelain, Titanium, Cobalt" },
  { image: "dusk", title: "Scenes", names: "Dusk, Ember, Tide" },
  { image: "pocket-lcd", title: "Instruments", names: "Pocket LCD, Amber tube, Night radio" },
] as const;

export function StylesSection() {
  if (!STYLES_ON_SALE) return null;
  return (
    <section id="styles" className="flex flex-col gap-10">
      <h2 className="home-section-title">Free to use.<br /><span>Styles if you want them, $9 once.</span></h2>
      <div className="grid gap-2 lg:grid-cols-3">
        {groups.map((group) => (
          <article key={group.image} className="home-feature-card">
            <div className="flex flex-1 items-center justify-center">
              <Image src={`/styles/${group.image}.png`} alt={`The open notch in the ${group.names.split(",")[0]} style`} width={1444} height={480} sizes="(min-width: 1024px) 400px, 90vw" className="h-auto w-full" />
            </div>
            <div className="min-h-20"><h3>{group.title}</h3><p>{group.names}.</p></div>
          </article>
        ))}
      </div>
      <div className="flex flex-wrap items-center justify-between gap-5">
        <p className="m-0 max-w-[620px] text-[15px] leading-[1.6] text-[var(--body)]">
          Nine styles, plus an editor for your own colors, finish or photo. Preview all of them in Settings before you pay. One license covers 3 Macs and includes new styles.
        </p>
        <Pill href={STYLES_CHECKOUT_URL} variant="soft">Get Styles for $9&nbsp; →</Pill>
      </div>
    </section>
  );
}
