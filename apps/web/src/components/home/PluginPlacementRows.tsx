"use client";

import { useState } from "react";

const plugins = [
  { name: "Quick Notes", placement: "Pinned left" },
  { name: "AI Agent Monitor", placement: "Pinned right" },
  { name: "Pocket", placement: "Rotating" },
];

export function PluginPlacementRows() {
  const [enabled, setEnabled] = useState([true, true, true]);

  return (
    <div className="overflow-hidden rounded-xl bg-[var(--raised)]">
      {plugins.map((plugin, index) => (
        <label key={plugin.name} className="flex h-12 cursor-pointer items-center gap-3 border-b border-[var(--rule)] px-4 text-[13px] last:border-0">
          <span className="min-w-0 flex-1">{plugin.name}</span>
          <span className="text-[var(--muted)]">{plugin.placement}</span>
          <input
            type="checkbox"
            checked={enabled[index]}
            onChange={(event) => setEnabled((current) => current.map((value, row) => row === index ? event.target.checked : value))}
            className="home-toggle"
            aria-label={`${enabled[index] ? "Disable" : "Enable"} ${plugin.name}`}
          />
        </label>
      ))}
    </div>
  );
}
