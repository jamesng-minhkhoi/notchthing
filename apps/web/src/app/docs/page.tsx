import type { Metadata } from "next";
import { DocsShell } from "@/components/docs/DocsShell";
import { DocsAnchorRedirect } from "@/components/docs/DocsAnchorRedirect";
import { DocsOverview } from "@/components/docs/DocsOverview";
import { LATEST_VERSION } from "@/lib/constants";

export const metadata: Metadata = {
  title: "Developer Docs",
  description: `Build native macOS notch plugins with @notchthing/sdk v2.1 (Host v${LATEST_VERSION}), preview in the browser simulator, test in CI, and publish to the open registry.`,
};

export default function DocsPage() {
  const structuredData = {
    "@context": "https://schema.org",
    "@type": "TechArticle",
    headline: `NotchThing Developer Docs — SDK v2.1 & Host v${LATEST_VERSION}`,
    description: "Developer documentation for NotchThing JavaScriptCore plugins, NotchNode SwiftUI primitives, SDK testing, and Local MCP.",
    url: "https://notchthing.vercel.app/docs",
    inLanguage: "en",
  };

  return <DocsShell title="Overview">
    <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(structuredData) }} />
    <DocsAnchorRedirect />
    <DocsOverview />
  </DocsShell>;
}
