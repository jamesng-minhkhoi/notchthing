import Link from "next/link";
import { CodeBlock } from "@/components/CodeBlock";
import { QuickstartCodeTabs } from "@/components/docs/QuickstartCodeTabs";
import { CLI_QUICKSTART, MANIFEST_CODE, MCP_CODE, MCP_CURL, PERMISSION_MATRIX, PUBLISH_CODE, TESTING_CODE } from "@/lib/docs-data";

const lead = "docs-lead";
const heading = "docs-section-heading";

export function DocsArticle({ slug }: { slug: string }) {
  if (slug === "quickstart") return <>
    <header className="docs-page-head"><h1>Quickstart</h1><p>Scaffold a plugin with the CLI and preview it in your browser.</p></header>
    <section id="create-a-plugin" className="docs-article-section"><h2 className={heading}>Create a plugin</h2><p className={lead}>Scaffold a plugin with <code>@notchthing/cli</code> and preview Collapsed, 172pt Overview Card, and Dedicated Expanded views live in your browser at <code>127.0.0.1:41925</code>.</p><CodeBlock filename="terminal" code={CLI_QUICKSTART} /></section>
    <section id="typescript" className="docs-article-section"><h2 className={heading}>TypeScript</h2><p className={lead}>Author with SDK TypeScript types, then bundle to a classic IIFE for JavaScriptCore.</p><QuickstartCodeTabs /></section>
    <p className="docs-next"><Link href="/docs/manifest">Next: manifest.json →</Link></p>
  </>;

  if (slug === "manifest") return <>
    <header className="docs-page-head"><h1>manifest.json</h1><p>Describe your plugin, entry point, permissions, and preferences in its manifest.</p></header>
    <section id="manifest-fields" className="docs-article-section"><h2 className={heading}>Manifest fields</h2><p className={lead}>All 11 core fields (including <code>repository</code>) are decoded by the Swift host. Declare <code>minHostVersion: "2.4.0"</code> when using <code>ctx.notes</code>, <code>ctx.files</code>, <code>ui.mosaic</code>, <code>ui.deck</code>, <code>ui.hoverRow</code>, or <code>onKeyDown</code>. <code>secret</code> preferences are stored in macOS Keychain.</p><CodeBlock filename="manifest.json" code={MANIFEST_CODE} /><p className={lead}>The manifest schema is available at <Link href="/schemas/manifest.schema.json">manifest.schema.json</Link>.</p></section>
    <p className="docs-next"><Link href="/docs/sdk">Next: SDK primitives →</Link></p>
  </>;

  if (slug === "testing") return <>
    <header className="docs-page-head"><h1>Simulator &amp; testing</h1><p>Preview plugins in the browser, then test state and host events in CI.</p></header>
    <section id="browser-simulator" className="docs-article-section"><h2 className={heading}>Browser simulator</h2><p className={lead}>Hot-reload into <code>~/Library/Application Support/NotchThing/DevPlugins/</code> and preview in Chrome with <code>npx @notchthing/cli dev ./my-plugin --preview</code>. People can change what their cards look like, so use color names like <code>primary</code> and <code>amber</code> instead of hex values, and try the Style switch in the simulator. A page taller than the notch scrolls.</p><CodeBlock filename="terminal" code={`npx @notchthing/cli dev ./my-plugin --preview`} /></section>
    <section id="test-in-ci" className="docs-article-section"><h2 className={heading}>Test in CI</h2><p className={lead}>Use <code>@notchthing/sdk/testing</code> with <code>harness.action</code>, <code>harness.event</code>, and <code>harness.keyDown</code>.</p><CodeBlock filename="test/plugin.test.mjs" code={TESTING_CODE} /></section>
    <p className="docs-next"><Link href="/docs/permissions">Next: Sandbox &amp; permissions →</Link></p>
  </>;

  if (slug === "permissions") return <>
    <header className="docs-page-head"><h1>Sandbox &amp; permissions</h1><p>Declare the host capabilities your plugin needs. Users approve them when installing.</p></header>
    <section id="permissions" className="docs-article-section"><h2 className={heading}>Permissions</h2><div className="docs-permission-table"><table><thead><tr><th>Permission</th><th>Unlocked APIs</th><th>Enforcement &amp; Notes</th></tr></thead><tbody>{PERMISSION_MATRIX.map((row) => <tr key={row.permission}><td><code>{row.permission}</code></td><td><code>{row.apis}</code></td><td>{row.scope}</td></tr>)}</tbody></table></div></section>
    <p className="docs-next"><Link href="/docs/mcp">Next: Local MCP →</Link></p>
  </>;

  if (slug === "mcp") return <>
    <header className="docs-page-head"><h1>Local MCP</h1><p>Connect coding agents to plugin tools through NotchThing’s loopback JSON-RPC server.</p></header>
    <section id="connect-an-agent" className="docs-article-section"><h2 className={heading}>Connect an agent</h2><p className={lead}>Enabled by default on loopback <code>127.0.0.1:41920/mcp</code> with a per-Mac Bearer token copyable in <strong>Settings → Advanced</strong>. Supports <code>initialize</code>, <code>tools/list</code>, and <code>tools/call</code> (64KB max body).</p><CodeBlock filename="mcp-config.json" code={MCP_CODE} /><CodeBlock filename="push-status.sh" code={MCP_CURL} /></section>
    <p className="docs-next"><Link href="/docs/publish">Next: Publish →</Link></p>
  </>;

  return <>
    <header className="docs-page-head"><h1>Publish</h1><p>Package a plugin for direct install or submit it to the open registry.</p></header>
    <section id="package-and-publish" className="docs-article-section"><h2 className={heading}>Package and publish</h2><p className={lead}>Install any plugin directly in NotchThing via <code>owner/repo</code>, a <code>notchthing://install?repo=owner/repo</code> link, a custom <code>registry.json</code>, or by dropping a <code>.zip</code> or folder in Settings → Plugins → Install. For curated listing, open a PR to <code>notchthing-registry</code> with an HTTPS <code>downloadUrl</code> and 64-hex <code>sha256</code>.</p><CodeBlock filename="package-release.sh" code={PUBLISH_CODE} /><p className={lead}><Link href="https://github.com/jamesng-minhkhoi/notchthing-registry" target="_blank" rel="noreferrer">Open notchthing-registry</Link> · <Link href="https://github.com/jamesng-minhkhoi/notchthing/tree/main/plugins" target="_blank" rel="noreferrer">View Reference Plugins</Link></p></section>
  </>;
}
