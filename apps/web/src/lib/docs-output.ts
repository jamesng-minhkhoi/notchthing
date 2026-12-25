import { SDK_API_ITEMS } from "./sdk-api";
import { CLI_QUICKSTART, MCP_CODE, MCP_CURL, MANIFEST_CODE, PERMISSION_MATRIX, PUBLISH_CODE, QUICKSTART_CLASSIC, QUICKSTART_TS_BUNDLE, RUNTIME_INVARIANTS, TESTING_CODE } from "./docs-data";

export function buildLlmsFullMarkdown(): string {
  const apiLines = SDK_API_ITEMS.map(
    (item) =>
      `- \`${item.signature}\` — ${item.description}${item.permission ? ` *(permission: \`${item.permission}\`)*` : ""}`,
  ).join("\n");

  const permLines = PERMISSION_MATRIX.map(
    (p) => `- \`${p.permission}\`: ${p.apis} — ${p.scope}`,
  ).join("\n");

  const invariantLines = RUNTIME_INVARIANTS.map(
    (inv) => `- **${inv.title}**: ${inv.detail}`,
  ).join("\n");

  return `# NotchThing Developer Documentation (SDK v2.1 · Host v2.4.4)

NotchThing executes plugins inside isolated macOS \`JavaScriptCore\` (\`JSVirtualMachine\`) sandboxes and renders declarative \`NotchNode\` JSON trees with native SwiftUI views.

## Critical Runtime Invariants (Read Before Generating Code)
${invariantLines}

## 1. Quickstart & CLI
\`\`\`bash
${CLI_QUICKSTART}
\`\`\`

### Zero-Build Classic \`plugin.js\` (Works Directly in NotchThing & Simulator)
\`\`\`js
${QUICKSTART_CLASSIC}
\`\`\`

### TypeScript + \`esbuild\` Bundle
\`\`\`ts
${QUICKSTART_TS_BUNDLE}
\`\`\`

## 2. \`manifest.json\` Schema (https://notchthing.vercel.app/schemas/manifest.schema.json)
Required fields enforced by host \`PluginManifest\`: \`id\`, \`name\`, \`shortName\`, \`icon\`, \`version\`, \`minHostVersion\`, \`author\`, \`repository\`, \`description\`, \`entry\`, \`permissions\`.
Use \`"minHostVersion": "2.4.0"\` when using \`ui.mosaic\`, \`ui.deck\`, \`ui.hoverRow\`, \`ctx.notes\`, \`ctx.files\`, \`ctx.clipboard.pasteToActiveApp\`, or \`onKeyDown\`, and \`"2.6.0"\` for \`live\` and \`summary\` in \`renderCollapsed\`.

\`\`\`json
${MANIFEST_CODE}
\`\`\`

## 3. Declarative UI Primitives, Context APIs & Host Events
Schema: https://notchthing.vercel.app/schemas/notch-node.schema.json

${apiLines}

## 4. Permission Matrix
${permLines}

## 5. Zero-macOS Unit Testing (\`@notchthing/sdk/testing\`)
\`createTestPlugin\` exposes \`mount()\`, \`unmount()\`, \`expand()\`, \`tick()\`, \`action(id, payload)\`, \`keyDown(key)\`, \`event(name, payload)\`, \`drop(payload)\`, \`mcp(toolName, args)\`, \`renderCollapsed()\`, \`renderCard()\`, and \`renderExpanded()\`.

\`\`\`js
${TESTING_CODE}
\`\`\`

## 6. Local MCP Bridge (\`127.0.0.1:41920/mcp\`)
Enabled by default on loopback \`127.0.0.1:41920/mcp\`. Copy your Bearer token from **Settings → Advanced**.
- Supported JSON-RPC 2.0 methods: \`initialize\` (protocol \`2024-11-05\`), \`tools/list\` (returns \`{ name, description, pluginId }\`), \`tools/call\` (accepts \`params.name\`, optional \`params.pluginId\`, and \`params.arguments\`).
- Max HTTP body: 64KB.

\`\`\`json
${MCP_CODE}
\`\`\`

\`\`\`bash
${MCP_CURL}
\`\`\`

## 7. Publishing Anywhere or to the Open Registry
Direct & deep-link installs supported without gatekeeping:
- \`notchthing://install?repo=owner/repo\` or \`https://notchthing.vercel.app/plugins?repo=owner/repo\`
- \`notchthing://install?url=https://.../plugin.zip\`
- \`notchthing://registry/add?url=https://.../registry.json\`
- Or drop any local \`.zip\` / folder in Settings → Plugins → + Install (inspect \`plugin.js\` before enabling).

\`\`\`bash
${PUBLISH_CODE}
\`\`\`
`;
}
