import type { ReactNode } from "react";

/** 16-unit stroke glyph, drawn as in the boards. */
export function Glyph({ size = 16, children }: { size?: number; children: ReactNode }) {
  return (
    <svg width={size} height={size} viewBox="0 0 16 16" fill="none" stroke="currentColor" strokeWidth="1.5" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      {children}
    </svg>
  );
}

export const glyphPaths = {
  music: <><path d="M6 12V3.6L13 2v8.4" /><circle cx="4" cy="12" r="2" /><circle cx="11" cy="10.4" r="2" /></>,
  timer: <><circle cx="8" cy="9" r="5.2" /><path d="M8 6.4V9M6.4 1.8h3.2" /></>,
  spark: <path d="M8 1.8l1.5 4.2 4.2 1.5-4.2 1.5L8 13.2 6.5 9 2.3 7.5 6.5 6z" />,
  tray: <><path d="M2.5 9.5v3a1 1 0 0 0 1 1h9a1 1 0 0 0 1-1v-3" /><path d="M8 2.2v7M5.2 6.6 8 9.4l2.8-2.8" /></>,
  note: <><rect x="3" y="2" width="10" height="12" rx="2.2" /><path d="M5.6 5.8h4.8M5.6 8.4h4.8M5.6 11h2.6" /></>,
  globe: <><circle cx="8" cy="8" r="6" /><path d="M2 8h12M8 2c1.8 1.7 2.6 3.7 2.6 6S9.8 12.3 8 14C6.2 12.3 5.4 10.3 5.4 8S6.2 3.7 8 2z" /></>,
  habit: <><circle cx="8" cy="8" r="6" /><path d="m5.4 8.1 1.8 1.8 3.5-3.6" /></>,
  wave: <path d="M2 8h1.5M5 5v6M8 3v10M11 5.5v5M14 8h-.5" />,
} satisfies Record<string, ReactNode>;

type GlyphName = keyof typeof glyphPaths;

const GREEN = "#30D158";
const AMBER = "#FF9F0A";
const BLUE = "#64D2FF";

const pluginGlyphs: Record<string, { glyph: GlyphName; color: string }> = {
  "com.notchthing.music": { glyph: "music", color: GREEN },
  "com.notchthing.focus-timer": { glyph: "timer", color: AMBER },
  "com.notchthing.agent-monitor": { glyph: "spark", color: AMBER },
  "com.notchthing.file-shelf": { glyph: "tray", color: BLUE },
  "com.notchthing.quick-notes": { glyph: "note", color: AMBER },
  "com.notchthing.world-clock": { glyph: "globe", color: BLUE },
  "com.notchthing.habit-tracker": { glyph: "habit", color: GREEN },
};

/** The plugin's glyph in its board colour; unknown plugins get none. */
export function pluginGlyph(id: string, size = 16): ReactNode | undefined {
  const entry = pluginGlyphs[id];
  if (!entry) return undefined;
  return <span className="inline-flex" style={{ color: entry.color }}><Glyph size={size}>{glyphPaths[entry.glyph]}</Glyph></span>;
}

const mono = "font-mono-tabular text-[10.5px] font-semibold";

function GlyphStatus({ glyph, color, size = 12, status, statusColor = "var(--muted)" }: { glyph: GlyphName; color: string; size?: number; status: string; statusColor?: string }) {
  return <>
    <span className="inline-flex" style={{ color }}><Glyph size={size}>{glyphPaths[glyph]}</Glyph></span>
    <span className={mono} style={{ color: statusColor }}>{status}</span>
  </>;
}

const notchContent: Record<string, ReactNode> = {
  "com.notchthing.music": <>
    <span className="flex items-center gap-1.5">
      <span aria-hidden="true" className="inline-flex items-center gap-0.5">
        {[7, 11, 5].map((height, index) => <span key={index} className="w-[2.5px] rounded-[1px] bg-[var(--accent)]" style={{ height }} />)}
      </span>
      Weightless
    </span>
    <span className={`${mono} text-[var(--muted)]`}>2:14</span>
  </>,
  "com.notchthing.focus-timer": <GlyphStatus glyph="timer" color={AMBER} status="24:59" statusColor={AMBER} />,
  "com.notchthing.agent-monitor": <>
    <span className="inline-flex h-[18px] items-center gap-[5px] rounded-[9px] bg-[rgba(255,159,10,.16)] px-[7px] text-[10px] text-[#FF9F0A]">
      <span className="h-[5px] w-[5px] rounded-[3px] bg-[#FF9F0A]" />Claude Code
    </span>
    <span className="inline-flex text-[var(--muted)]"><Glyph size={12}>{glyphPaths.wave}</Glyph></span>
  </>,
  "com.notchthing.file-shelf": <GlyphStatus glyph="tray" color={BLUE} status="3 files" statusColor={BLUE} />,
  "com.notchthing.quick-notes": <GlyphStatus glyph="note" color={AMBER} size={11} status="6 notes" />,
  "com.notchthing.world-clock": <GlyphStatus glyph="globe" color={BLUE} size={11} status="02:42" />,
  "com.notchthing.habit-tracker": <GlyphStatus glyph="habit" color={GREEN} status="2/4" />,
};

/** The black mini notch drawn in each plugin pane. */
export function MiniNotch({ id, fallback, height = 92 }: { id: string; fallback: string; height?: number }) {
  return (
    <div className="flex shrink-0 items-start justify-center rounded-xl bg-[radial-gradient(90%_90%_at_50%_0%,#1F211C_0%,#0B0C0A_80%)]" style={{ height }}>
      <div className="flex h-[30px] w-[170px] items-center justify-between rounded-b-[13px] bg-black px-[11px] text-[11px] font-semibold text-[var(--ink)] shadow-[inset_0_0_0_.5px_rgba(255,255,255,.14)]">
        {notchContent[id] ?? <span className="min-w-0 truncate">{fallback}</span>}
      </div>
    </div>
  );
}
