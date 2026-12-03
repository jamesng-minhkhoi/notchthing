import type { Metadata } from "next";
import Link from "next/link";
import { AlertTriangle, ArrowLeft, ExternalLink } from "lucide-react";
import { CodeBlock } from "@/components/CodeBlock";
import { DocsAgentBar, QuickstartCodeTabs } from "@/components/DocsAgentBar";
import { DocsExplorer } from "@/components/DocsExplorer";
import {
  LocalMcpDiagram,
  NotchSurfacesDiagram,
  PrimitiveSpecimenGrid,
  SandboxRuntimeDiagram,
} from "@/components/DocsIllustrations";
import {
  CLI_QUICKSTART,
  MANIFEST_CODE,
  MCP_CODE,
  MCP_CURL,
  PERMISSION_MATRIX,
  PUBLISH_CODE,
  RUNTIME_INVARIANTS,
  TESTING_CODE,
  buildLlmsFullMarkdown,
} from "@/lib/docs-data";

export const metadata: Metadata = {
  title: "Developer Docs",
  description:
    "Build native macOS notch plugins in TypeScript or classic ES2022 with @notchthing/sdk v2.1 (Host v2.4.4), preview in the browser simulator, test in CI, and publish to the open registry.",
};

const NAV_ITEMS = [
  { id: "invariants", label: "Runtime Invariants" },
  { id: "quickstart", label: "Quickstart & Surfaces" },
  { id: "manifest", label: "manifest.json" },
  { id: "primitives", label: "SDK Explorer & Visuals" },
  { id: "simulator-testing", label: "Simulator & Testing" },
  { id: "permissions", label: "Sandbox & Events" },
  { id: "local-mcp", label: "Local MCP (Advanced)" },
  { id: "publish", label: "Publish (.zip + SHA-256)" },
];

const TECH_ARTICLE_LD = {
  "@context": "https://schema.org",
  "@type": "TechArticle",
  headline: "NotchThing Developer Docs — SDK v2.1 & Host v2.4.4",
  description:
    "Developer specification for NotchThing JavaScriptCore plugins, NotchNode SwiftUI primitives, @notchthing/sdk/testing, and Local MCP JSON-RPC 2.0.",
  url: "https://notchthing.vercel.app/docs",
  inLanguage: "en",
};

export default function DocsPage() {
  const fullMarkdown = buildLlmsFullMarkdown();

  return (
    <div className="mx-auto max-w-[960px] px-6 py-14 sm:py-18">
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: JSON.stringify(TECH_ARTICLE_LD) }}
      />

      <Link
        href="/"
        className="mb-8 inline-flex items-center gap-1.5 text-[12.5px] font-medium text-[#737373] transition-colors hover:text-[#171717]"
      >
        <ArrowLeft className="h-3.5 w-3.5" />
        <span>Back to NotchThing</span>
      </Link>

      <div className="grid grid-cols-1 gap-12 md:grid-cols-12">
        {/* Sticky Left Sidebar */}
        <aside className="hidden md:col-span-3 md:block">
          <div className="sticky top-14 space-y-1">
            <p className="font-mono-tabular mb-3 px-2.5 text-[11px] font-medium text-[#a3a3a3]">
              SDK v2.1 · Host v2.4.4
            </p>
            {NAV_ITEMS.map((item) => (
              <a
                key={item.id}
                href={`#${item.id}`}
                className="block rounded-[8px] px-2.5 py-1.5 text-[13px] font-normal text-[#737373] transition-colors hover:bg-black/[0.05] hover:text-[#171717]"
              >
                {item.label}
              </a>
            ))}
          </div>
        </aside>

        {/* Main Technical Content */}
        <div className="min-w-0 space-y-14 md:col-span-9">
          <header className="space-y-4">
            <div className="flex flex-wrap items-center gap-2">
              <p className="text-[11.5px] font-medium text-[#a3a3a3]">NotchThing for Developers</p>
              <span className="rounded-full bg-[#30d158]/14 px-2.5 py-0.5 text-[10.5px] font-semibold text-[#1c8a38]">
                Synced with Host v2.4.4
              </span>
            </div>
            <h1 className="text-[28px] leading-[1.14] font-medium tracking-[-0.03em] text-[#171717] sm:text-[34px]">
              Build native MacBook notch plugins in TypeScript.
            </h1>
            <p className="text-[14.5px] leading-[1.6] font-normal text-[#737373]">
              NotchThing runs plugins inside isolated macOS{" "}
              <code className="font-mono-tabular text-[13px] text-[#171717]">JavaScriptCore</code>{" "}
              VMs and renders your declarative{" "}
              <code className="font-mono-tabular text-[13px] text-[#171717]">NotchNode</code> tree in
              native SwiftUI. Zero Xcode needed, Apple Notarization-safe, and 0% CPU when disabled.
            </p>

            <DocsAgentBar fullMarkdown={fullMarkdown} />
          </header>

          {/* Runtime Invariants */}
          <section id="invariants" className="scroll-mt-16 space-y-3">
            <div className="flex items-center gap-2 text-[13px] font-semibold text-[#171717]">
              <AlertTriangle className="h-4 w-4 text-[#d97706]" />
              <span>Critical Runtime Invariants (For Humans &amp; Coding Agents)</span>
            </div>
            <div className="grid gap-3 sm:grid-cols-2">
              {RUNTIME_INVARIANTS.map((inv) => (
                <div key={inv.title} className="tactile-card rounded-[14px] p-4">
                  <div className="text-[13px] font-medium text-[#171717]">{inv.title}</div>
                  <p className="mt-1 text-[12.5px] leading-[1.55] text-[#737373]">{inv.detail}</p>
                </div>
              ))}
            </div>
          </section>

          {/* 1. Quickstart & Three-Surface Visual */}
          <section id="quickstart" className="scroll-mt-16 space-y-4">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              1. Quickstart (<code className="font-mono-tabular text-[16px]">@notchthing/sdk</code>)
            </h2>
            <p className="text-[14px] leading-[1.6] font-normal text-[#737373]">
              Scaffold a plugin with{" "}
              <code className="font-mono-tabular text-[#171717]">@notchthing/cli</code> and preview
              Collapsed, 172pt Overview Card, and Dedicated Expanded views live in your browser at{" "}
              <code className="font-mono-tabular text-[#171717]">127.0.0.1:41925</code>.
            </p>

            <NotchSurfacesDiagram />

            <CodeBlock filename="terminal" code={CLI_QUICKSTART} />
            <p className="pt-1 text-[14px] leading-[1.6] font-normal text-[#737373]">
              Notice{" "}
              <code className="font-mono-tabular text-[#171717]">
                renderCollapsed(state, ctx)
              </code>
              ,{" "}
              <code className="font-mono-tabular text-[#171717]">renderCard(state, ctx)</code>, and{" "}
              <code className="font-mono-tabular text-[#171717]">renderExpanded(state, ctx)</code>{" "}
              all receive <code className="font-mono-tabular text-[#171717]">ctx</code>, and{" "}
              <code className="font-mono-tabular text-[#171717]">ui.orb(&#123; ... &#125;)</code>{" "}
              takes a single options object.
            </p>
            <QuickstartCodeTabs />
          </section>

          {/* 2. Manifest */}
          <section id="manifest" className="scroll-mt-16 space-y-3.5">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              2. Plugin Manifest (<code className="font-mono-tabular text-[16px]">manifest.json</code>)
            </h2>
            <p className="text-[14px] leading-[1.6] font-normal text-[#737373]">
              All 11 core fields (including{" "}
              <code className="font-mono-tabular text-[#171717]">repository</code>) are decoded by
              the Swift host. Declare{" "}
              <code className="font-mono-tabular text-[#171717]">minHostVersion: &quot;2.4.0&quot;</code>{" "}
              when using <code className="font-mono-tabular text-[#171717]">ctx.notes</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">ctx.files</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">ui.mosaic</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">ui.deck</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">ui.hoverRow</code>, or{" "}
              <code className="font-mono-tabular text-[#171717]">onKeyDown</code>.{" "}
              <code className="font-mono-tabular text-[#171717]">secret</code> preferences are
              stored in macOS Keychain.
            </p>
            <CodeBlock filename="manifest.json" code={MANIFEST_CODE} />
          </section>

          {/* 3. Visual Specimens & Searchable SDK Explorer */}
          <section id="primitives" className="scroll-mt-16 space-y-4">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              3. Visual Primitives &amp; Searchable SDK Explorer
            </h2>
            <p className="text-[14px] leading-[1.6] font-normal text-[#737373]">
              Live OLED appearance preview of key{" "}
              <code className="font-mono-tabular text-[#171717]">NotchNode</code> primitives
              followed by a filterable reference of every UI builder, context bridge, and event.
            </p>
            <PrimitiveSpecimenGrid />
            <DocsExplorer />
          </section>

          {/* 4. Simulator & Testing */}
          <section id="simulator-testing" className="scroll-mt-16 space-y-3.5">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              4. Browser Simulator &amp; Zero-macOS Unit Tests
            </h2>
            <p className="text-[14px] leading-[1.6] font-normal text-[#737373]">
              Hot-reload into{" "}
              <code className="font-mono-tabular text-[#171717]">
                ~/Library/Application Support/NotchThing/DevPlugins/
              </code>{" "}
              and preview in Chrome with{" "}
              <code className="font-mono-tabular text-[#171717]">
                npx @notchthing/cli dev ./my-plugin --preview
              </code>
              . In CI, test with{" "}
              <code className="font-mono-tabular text-[#171717]">@notchthing/sdk/testing</code> (
              <code className="font-mono-tabular text-[#171717]">harness.action</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">harness.event</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">harness.keyDown</code>):
            </p>
            <CodeBlock filename="test/plugin.test.mjs" code={TESTING_CODE} />
          </section>

          {/* 5. Sandbox Permissions & Host Events */}
          <section id="permissions" className="scroll-mt-16 space-y-4">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              5. Sandbox Pipeline, Permissions &amp; Host Events
            </h2>
            <SandboxRuntimeDiagram />
            <div className="tactile-card overflow-x-auto rounded-[16px]">
              <table className="w-full min-w-[540px] text-left text-[13px]">
                <thead className="border-b border-black/[0.06] bg-black/[0.02] text-[11.5px] text-[#737373]">
                  <tr>
                    <th className="px-4 py-2.5 font-medium">Permission</th>
                    <th className="px-4 py-2.5 font-medium">Unlocked APIs</th>
                    <th className="px-4 py-2.5 font-medium">Enforcement &amp; Notes</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-black/[0.05] text-[#737373]">
                  {PERMISSION_MATRIX.map((row) => (
                    <tr key={row.permission}>
                      <td className="font-mono-tabular px-4 py-2.5 text-[12px] text-[#171717]">
                        {row.permission}
                      </td>
                      <td className="font-mono-tabular px-4 py-2.5 text-[12px] text-[#171717]">
                        {row.apis}
                      </td>
                      <td className="px-4 py-2.5">{row.scope}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </section>

          {/* 6. Local MCP */}
          <section id="local-mcp" className="scroll-mt-16 space-y-3.5">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              6. Local MCP Bridge (Settings → Advanced)
            </h2>
            <p className="text-[14px] leading-[1.6] font-normal text-[#737373]">
              Enabled by default on loopback{" "}
              <code className="font-mono-tabular text-[#171717]">127.0.0.1:41920/mcp</code> with a
              per-Mac Bearer token copyable in <strong>Settings → Advanced</strong>. Supports{" "}
              <code className="font-mono-tabular text-[#171717]">initialize</code>,{" "}
              <code className="font-mono-tabular text-[#171717]">tools/list</code>, and{" "}
              <code className="font-mono-tabular text-[#171717]">tools/call</code> (64KB max body).
            </p>
            <LocalMcpDiagram />
            <CodeBlock filename="mcp-config.json" code={MCP_CODE} />
            <CodeBlock filename="push-status.sh" code={MCP_CURL} />
          </section>

          {/* 7. Publish */}
          <section id="publish" className="scroll-mt-16 space-y-4">
            <h2 className="text-[19px] font-medium tracking-[-0.02em] text-[#171717]">
              7. Publish Anywhere or to the Open Registry
            </h2>
            <p className="text-[14px] leading-[1.6] font-normal text-[#737373]">
              Install any plugin directly in NotchThing via{" "}
              <code className="font-mono-tabular text-[#171717]">owner/repo</code>, a{" "}
              <code className="font-mono-tabular text-[#171717]">notchthing://install?repo=owner/repo</code>{" "}
              link, a custom <code className="font-mono-tabular text-[#171717]">registry.json</code>,
              or by dropping a <code className="font-mono-tabular text-[#171717]">.zip</code> or
              folder in{" "}
              <Link href="/plugins" className="text-[#171717] underline underline-offset-4">
                /plugins
              </Link>{" "}
              and Settings → Plugins → Install. For curated listing, open a PR to{" "}
              <code className="font-mono-tabular text-[#171717]">notchthing-registry</code> with an
              HTTPS <code className="font-mono-tabular text-[#171717]">downloadUrl</code> and 64-hex{" "}
              <code className="font-mono-tabular text-[#171717]">sha256</code>.
            </p>

            <CodeBlock filename="package-release.sh" code={PUBLISH_CODE} />

            <div className="flex flex-wrap gap-2.5 pt-1">
              <a
                href="https://github.com/jamesng-minhkhoi/notchthing-registry"
                target="_blank"
                rel="noopener noreferrer"
                className="tactile-cta inline-flex h-10 items-center gap-2 rounded-full px-5 text-[13px] font-medium"
              >
                <span>Open notchthing-registry</span>
                <ExternalLink className="h-3.5 w-3.5" />
              </a>
              <a
                href="https://github.com/jamesng-minhkhoi/notchthing/tree/main/plugins"
                target="_blank"
                rel="noopener noreferrer"
                className="tactile-ghost inline-flex h-10 items-center gap-2 rounded-full px-4.5 text-[13px] font-medium"
              >
                <span>View Reference Plugins</span>
                <ExternalLink className="h-3.5 w-3.5 text-[#737373]" />
              </a>
            </div>
          </section>
        </div>
      </div>
    </div>
  );
}
