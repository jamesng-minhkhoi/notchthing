"use client";

import { useMemo, useState, type ReactNode } from "react";
import { Search } from "lucide-react";
import { SDK_API_ITEMS, type SdkApiItem, type SdkCategory } from "@/lib/sdk-api";
import { CopyButton } from "@/components/ui/CopyButton";
import { IndexPane, type IndexPaneItem } from "@/components/ui/IndexPane";

const categoryNames: Record<Exclude<SdkCategory, "all">, string> = { layout: "Layout", display: "Display", interactive: "Interactive", data: "Data", context: "Context", manifest: "Manifest" };
const heatmapLevels = [0.15, 0.4, 0.8, 0.2, 0.6, 1, 0.3, 0.15, 0.5, 0.7, 0.2, 0.9, 0.4, 0.15, 0.6, 0.3, 0.8, 0.5, 0.2, 0.9, 0.1, 0.6, 0.4, 1];

/** Mono index label: the leading dotted name of the signature, e.g. `ui.ring`, `ctx.storage`, `onEvent`. */
function primitiveName(signature: string) {
  return signature.match(/^[A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*/)?.[0] ?? signature;
}

const previews: Record<string, ReactNode> = {
  "ui.ring": <span className="docs-sdk-ring">78%</span>,
  "ui.badge": <span className="docs-sdk-badge"><i />Claude Code</span>,
  "ui.segmented": <span className="docs-sdk-segmented"><b>Live</b><span>Usage</span></span>,
  "ui.heatmap": <span className="docs-sdk-heatmap">{heatmapLevels.map((level, index) => <i key={index} style={{ background: `rgba(48,209,88,${level})` }} />)}</span>,
  "ui.button": <span className="docs-sdk-buttons"><b>Save</b><span>Skip</span></span>,
  "ui.text": <span className="docs-sdk-text">24:59</span>,
};

function sdkItem(item: SdkApiItem): IndexPaneItem {
  const name = primitiveName(item.signature);
  const preview = previews[name];
  return {
    id: item.signature,
    label: name,
    group: categoryNames[item.category],
    content: <div className="docs-sdk-pane"><code className="docs-sdk-signature">{item.signature}</code><p>{item.description}</p>{item.permission && <span className="docs-sdk-permission">Permission: {item.permission}</span>}{preview && <div className="docs-sdk-stage">{preview}</div>}<CopyButton value={item.signature} className="docs-sdk-copy self-start" /></div>,
  };
}

const defaultSignature = SDK_API_ITEMS.find((item) => primitiveName(item.signature) === "ui.ring")?.signature;

export function DocsSDK() {
  const [filter, setFilter] = useState("");
  const filtered = useMemo(() => SDK_API_ITEMS.filter((item) => `${item.signature} ${item.description} ${item.category}`.toLowerCase().includes(filter.trim().toLowerCase())), [filter]);
  const items = useMemo(() => filtered.map(sdkItem), [filtered]);

  return <>
    <header className="docs-page-head docs-sdk-head"><h1>SDK primitives</h1><p><strong>Hover a name to see it, click to keep it open.</strong> {SDK_API_ITEMS.length} building blocks; each returns plain data and the host draws it.</p></header>
    <label className="docs-filter"><Search size={14} aria-hidden="true" /><span className="sr-only">Filter SDK primitives</span><input value={filter} onChange={(event) => setFilter(event.target.value)} placeholder="Filter e.g. hoverRow, cursor, notes…" /><span>{filtered.length} / {SDK_API_ITEMS.length}</span></label>
    {filtered.length ? <IndexPane key={filtered[0]?.signature} items={items} defaultId={defaultSignature} title="SDK primitives" paneHeight={420} indexWidth={200} className="docs-sdk-index" /> : <p className="docs-empty-results">No SDK items match “{filter}”.</p>}
  </>;
}
