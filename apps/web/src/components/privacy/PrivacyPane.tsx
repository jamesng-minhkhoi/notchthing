import type { ReactNode } from "react";
import { Glyph, glyphPaths } from "@/components/plugins/PluginGlyphs";

export const privacyGlyphs = {
  music: glyphPaths.music,
  pocket: glyphPaths.tray,
  notes: glyphPaths.note,
  key: <><circle cx="5.5" cy="10.5" r="3" /><path d="m7.6 8.4 5.4-5.4M11 4.9l1.6 1.6" /></>,
  sync: <><path d="M13.5 8A5.5 5.5 0 0 1 3.6 11.3M2.5 8a5.5 5.5 0 0 1 9.9-3.3" /><path d="M12.6 2v2.9H9.7M3.4 14v-2.9h2.9" /></>,
  zip: <><path d="M4 1.8h5.5L12.5 5v9.2H4z" /><path d="M7 3.5h1M7 5.5h1M7 7.5h1M6.5 9.5h2v2h-2z" /></>,
  plugins: <><rect x="2" y="2" width="5" height="5" rx="1.5" /><rect x="9" y="2" width="5" height="5" rx="1.5" /><rect x="2" y="9" width="5" height="5" rx="1.5" /><rect x="9" y="9" width="5" height="5" rx="1.5" /></>,
  lock: <><rect x="3.5" y="7" width="9" height="7" rx="1.8" /><path d="M5.5 7V5a2.5 2.5 0 0 1 5 0v2" /></>,
  globe: glyphPaths.globe,
  screen: <><rect x="1.8" y="3" width="12.4" height="8" rx="1.6" /><path d="M5.5 13.8h5" /></>,
  mic: <><rect x="6" y="2" width="4" height="7.5" rx="2" /><path d="M3.8 7.8a4.2 4.2 0 0 0 8.4 0M8 12v2.2" /></>,
  wave: glyphPaths.wave,
} satisfies Record<string, ReactNode>;

export type PrivacyGlyph = keyof typeof privacyGlyphs;

export function PrivacyIcon({ name, size = 16 }: { name: PrivacyGlyph; size?: number }) {
  return <Glyph size={size}>{privacyGlyphs[name]}</Glyph>;
}

/** Pointer pane, per the board: meta line, 22px icon with a 19px title, then the body. */
export function PrivacyDetail({ icon, title, text, host }: { icon: PrivacyGlyph; title: string; text: string; host?: string }) {
  return <div className="flex h-full flex-col gap-3.5">
    <span className="inline-flex items-center gap-2 text-[13px] text-[var(--muted)]">
      <PrivacyIcon name={host ? "globe" : "lock"} size={13} />
      {host ? <span>Goes online · <span className="font-mono-tabular text-[var(--ink)]">{host}</span></span> : "Stays on your Mac"}
    </span>
    <div className="mt-1.5 flex items-center gap-3 text-[var(--ink)]">
      <PrivacyIcon name={icon} size={22} />
      <h3 className="text-[19px] font-normal text-[var(--ink)]">{title}</h3>
    </div>
    <p className="m-0 text-[15px] leading-[1.6] text-[var(--body)]">{text}</p>
  </div>;
}

/** Touch accordion body: the text, then the host in mono. */
export function PrivacyTouchBody({ text, host }: { text: string; host?: string }) {
  return <>
    <p className="mb-1.5 mt-0 text-[14.5px] leading-[1.55] text-[var(--body)]">{text}</p>
    {host && <span className="font-mono-tabular text-[12px] text-[var(--muted)]">{host}</span>}
  </>;
}

const neverAsked: Array<{ label: string; icon: PrivacyGlyph }> = [
  { label: "Screen Recording", icon: "screen" },
  { label: "Microphone", icon: "mic" },
  { label: "System Audio", icon: "wave" },
];

/** The struck-through permission pills on the tide card. */
export function NeverAskedPills() {
  return <div className="flex flex-wrap justify-center gap-2">
    {neverAsked.map((item) => (
      <span key={item.label} className="inline-flex h-[38px] items-center gap-[7px] whitespace-nowrap rounded-full bg-[var(--pill)] px-3.5 text-[13px] font-medium text-[var(--paper)] shadow-[0_10px_30px_rgba(0,0,0,.25)] sm:h-11 sm:px-[18px] sm:text-[14.5px]">
        <PrivacyIcon name={item.icon} size={14} />
        <span className="line-through decoration-[rgba(16,18,15,.55)]">{item.label}</span>
      </span>
    ))}
  </div>;
}
