"use client";

import { useMemo, useState } from "react";
import { Search } from "lucide-react";
import { SDK_API_ITEMS, type SdkCategory } from "@/lib/docs-data";

const CATEGORIES: Array<{ id: SdkCategory; label: string }> = [
  { id: "all", label: "All APIs" },
  { id: "layout", label: "Layout" },
  { id: "display", label: "Display & Brand" },
  { id: "interactive", label: "Interactive" },
  { id: "data", label: "Data & Rows" },
  { id: "context", label: "Context & Events" },
  { id: "manifest", label: "Manifest & MCP" },
];

export function DocsExplorer() {
  const [category, setCategory] = useState<SdkCategory>("all");
  const [query, setQuery] = useState("");

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    return SDK_API_ITEMS.filter((item) => {
      const catMatch = category === "all" || item.category === category;
      const qMatch =
        !q ||
        item.signature.toLowerCase().includes(q) ||
        item.description.toLowerCase().includes(q) ||
        (item.permission?.toLowerCase().includes(q) ?? false);
      return catMatch && qMatch;
    });
  }, [category, query]);

  return (
    <div className="space-y-3">
      <div className="flex flex-wrap items-center justify-between gap-2.5">
        <div className="flex flex-wrap gap-1.5">
          {CATEGORIES.map((cat) => {
            const active = category === cat.id;
            return (
              <button
                key={cat.id}
                type="button"
                onClick={() => setCategory(cat.id)}
                className={`rounded-full px-3 py-1 text-[12px] font-medium transition-colors ${
                  active
                    ? "bg-[#171717] text-white"
                    : "border border-black/10 bg-white text-[#737373] hover:text-[#171717]"
                }`}
              >
                {cat.label}
                {cat.id === "all" ? ` (${SDK_API_ITEMS.length})` : ""}
              </button>
            );
          })}
        </div>

        <label className="relative block min-w-[210px] flex-1 sm:max-w-[240px]">
          <Search className="pointer-events-none absolute top-1/2 left-3 h-3.5 w-3.5 -translate-y-1/2 text-[#a3a3a3]" />
          <input
            type="search"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Filter e.g. hoverRow, cursor, notes..."
            aria-label="Filter SDK primitives and APIs"
            className="w-full rounded-full border border-black/10 bg-white py-1.5 pr-3 pl-8 text-[12.5px] text-[#171717] placeholder:text-[#a3a3a3] focus:border-black/30 focus:outline-none"
          />
        </label>
      </div>

      <div className="tactile-card overflow-x-auto rounded-[16px]">
        <table className="w-full min-w-[540px] text-left text-[13px]">
          <thead className="border-b border-black/[0.06] bg-black/[0.02] text-[11.5px] text-[#737373]">
            <tr>
              <th className="px-4 py-2.5 font-medium">API / Signature</th>
              <th className="px-4 py-2.5 font-medium">SwiftUI / Host Behavior</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-black/[0.05] text-[#737373]">
            {filtered.length === 0 ? (
              <tr>
                <td colSpan={2} className="px-4 py-8 text-center text-[13px] text-[#a3a3a3]">
                  No SDK primitives or host APIs match &ldquo;{query}&rdquo;.
                </td>
              </tr>
            ) : (
              filtered.map((item) => (
                <tr key={item.signature}>
                  <td className="font-mono-tabular px-4 py-2.5 align-top text-[12px] text-[#171717]">
                    <div className="flex flex-wrap items-center gap-1.5">
                      <span>{item.signature}</span>
                      {item.badge && (
                        <span className="rounded-full bg-[#30d158]/14 px-2 py-0.5 text-[10px] font-semibold text-[#1c8a38]">
                          {item.badge}
                        </span>
                      )}
                      {item.permission && (
                        <span className="rounded-full bg-black/[0.05] px-2 py-0.5 text-[10px] font-medium text-[#737373]">
                          perm: {item.permission}
                        </span>
                      )}
                    </div>
                  </td>
                  <td className="px-4 py-2.5 align-top font-normal leading-[1.55]">
                    {item.description}
                  </td>
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>
    </div>
  );
}
