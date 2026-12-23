import Link from "next/link";
import { Check, Music2, Sparkles, Timer } from "lucide-react";
import { Pill } from "@/components/ui/Pill";
import { HomeFaq } from "./HomeFaq";
import { StylesSection } from "./StylesSection";
import { PluginPlacementRows } from "./PluginPlacementRows";

const checklist = [
  "Seven optional defaults. Disable anything for 0% CPU.",
  "One-click registry with SHA-256 verified plugins.",
  "Sandboxed JS/TS SDK with a live browser simulator.",
  "Local MCP on 127.0.0.1:41920 and /llms.txt built in.",
];

const fixedFeatures = [
  "Hardcoded tabs. Wait months for new widgets.",
  "Bundled features you can’t swap out.",
  "Closed source, no plugin SDK or simulator.",
  "No local MCP bridge or agent status protocol.",
];

function FeatureCards() {
  return (
    <div className="grid grid-cols-1 gap-2 md:grid-cols-2 xl:grid-cols-3">
      <article className="home-feature-card">
        <div className="flex flex-1 items-center justify-center">
          <div className="w-[240px] overflow-hidden rounded-xl bg-[var(--raised)]">
            {["Music Stash", "Habit Tracker"].map((name, index) => (
              <label key={name} className="flex h-11 cursor-pointer items-center justify-between border-b border-[var(--rule)] px-3.5 text-[13px] last:border-0">
                <span className="flex items-center gap-2.5">{index === 0 ? <Music2 size={14} /> : <Check size={14} />}{name}</span>
                <input type="checkbox" defaultChecked={index === 0} className="home-toggle" aria-label={`${name} enabled`} />
              </label>
            ))}
          </div>
        </div>
        <div className="min-h-20"><h3>Defaults are optional.</h3><p>Keep what fits your day. Off means 0% CPU.</p></div>
      </article>
      <article className="home-feature-card">
        <div className="flex flex-1 items-center justify-center">
          <div className="flex max-w-[260px] flex-wrap justify-center gap-1.5">
            {["GitHub PRs", "Linear", "Deploy CI"].map((name) => <span key={name} className="rounded-full bg-[var(--tile)] px-3 py-2 text-[13px]">{name}</span>)}
            <Link href="/plugins" className="rounded-full bg-[rgba(242,113,28,.16)] px-3 py-2 text-[13px] font-medium text-[var(--accent)]">+ Install</Link>
          </div>
        </div>
        <div className="min-h-20"><h3>An open registry.</h3><p>Install community plugins in one click, SHA-256 verified.</p></div>
      </article>
      <article className="home-feature-card">
        <div className="flex flex-1 items-center justify-center">
          <pre className="font-mono-tabular m-0 w-[260px] rounded-xl bg-black p-4 text-[12px] leading-[1.6]"><span className="text-[var(--accent)]">definePlugin</span>({"{"}{"\n"}  renderCard: (s) =&gt;{"\n"}    ui.ring(s.progress){"\n"}{"}"})</pre>
        </div>
        <div className="min-h-20"><h3>A JavaScriptCore SDK.</h3><p>Write plain JS or TS. It renders as native SwiftUI, no Xcode.</p></div>
      </article>
      <article className="home-feature-card">
        <div className="flex flex-1 items-center justify-center">
          <div className="flex w-[260px] items-center justify-between rounded-full bg-black px-4 py-3 text-[13px]">
            <span className="flex items-center gap-2"><Sparkles size={14} className="text-[var(--accent)]" />Claude</span><span className="font-mono-tabular text-[var(--muted)]">/llms.txt</span>
          </div>
        </div>
        <div className="min-h-20"><h3>Ask AI to build it.</h3><p>Point Claude, Codex or Cursor at /llms.txt or the local MCP server.</p></div>
      </article>
      <article className="home-feature-card">
        <div className="flex flex-1 items-center justify-center">
          <div className="flex w-[280px] items-center justify-between rounded-full bg-black px-4 py-3 text-[13px]"><span className="flex items-center gap-2 text-[var(--accent)]"><Timer size={14} />25:00</span><span className="flex items-center gap-2"><Sparkles size={14} />Agents</span></div>
        </div>
        <div className="min-h-20"><h3>Pin anything to either side.</h3><p>Drag a plugin onto the left or right of the camera.</p></div>
      </article>
      <article className="home-feature-card">
        <div className="flex flex-1 items-center justify-center">
          <div className="relative h-[140px] w-[250px] rounded-xl bg-gradient-to-br from-[#557ae8] via-[#3348aa] to-[#643a80]"><span className="absolute right-3 top-3 rounded-full bg-black px-3 py-1 text-[11px]">● My plugin</span></div>
        </div>
        <div className="min-h-20"><h3>Any display.</h3><p>A floating pill on screens without a notch. No telemetry.</p></div>
      </article>
    </div>
  );
}

export function HomeSections() {
  return (
    <div className="mx-auto flex max-w-[1312px] flex-col gap-[112px] px-[clamp(20px,4vw,64px)] pb-24 pt-[112px]">
      <section className="flex flex-col gap-10">
        <h2 className="home-section-title">Defaults to start with.<br /><span>An open notch platform to make yours.</span></h2>
        <FeatureCards />
      </section>

      <section className="grid gap-2 lg:grid-cols-2">
        <article className="home-action-card">
          <div><h2>Install in one click.</h2><p>Every plugin runs sandboxed, with permissions you can switch off.</p></div>
          <PluginPlacementRows />
          <Pill href="/plugins" variant="soft" className="self-start">Explore the registry&nbsp; →</Pill>
        </article>
        <article className="home-action-card">
          <div><h2>Build or ask AI to build anything.</h2><p>Scaffold a plugin and preview it in your browser.</p></div>
          <div className="font-mono-tabular rounded-xl bg-black p-5 text-[12px] leading-[1.8] text-[var(--muted)]"><div><span className="text-[var(--ink)]">$</span> npx @notchthing/cli init my-widget</div><div><span className="text-[var(--ink)]">$</span> npx @notchthing/cli dev ./my-widget --preview</div><div>→ preview on 127.0.0.1:41925</div></div>
          <div className="flex flex-wrap gap-2"><Pill href="/docs" variant="soft">Developer docs&nbsp; →</Pill><Pill href="/llms.txt" variant="soft">/llms.txt for AI&nbsp; →</Pill></div>
        </article>
      </section>

      <section className="grid gap-7 lg:grid-cols-[.7fr_1.3fr] lg:gap-10">
        <h2 className="home-section-title">Built around your checklist.<br /><span>Not someone else’s.</span></h2>
        <ul className="m-0 list-none border-b border-[var(--rule)] p-0">
          {checklist.map((text, index) => (
            <li key={text} className="home-compare-row">
              <span aria-hidden="true" className="text-[18px] leading-[1.3] text-[var(--accent)]">+</span>
              <span className="flex flex-col gap-1.5">
                <span className="home-compare-us">{text}</span>
                <span className="text-[13.5px] leading-[1.45] text-[var(--muted)]"><span className="home-compare-tag">others</span>{fixedFeatures[index]}</span>
              </span>
            </li>
          ))}
        </ul>
      </section>

      <StylesSection />

      <HomeFaq />
    </div>
  );
}
