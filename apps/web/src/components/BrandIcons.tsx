import type { SVGProps } from "react";

export function AppleLogo(props: SVGProps<SVGSVGElement>) {
  return (
    <svg viewBox="0 0 14 17" fill="currentColor" aria-hidden="true" {...props}>
      <path d="M11.6 8.98c-.02-1.85 1.51-2.75 1.58-2.79-.86-1.26-2.2-1.43-2.67-1.45-1.13-.12-2.22.67-2.8.67-.58 0-1.47-.65-2.42-.63-1.24.02-2.39.72-3.03 1.84-1.3 2.25-.33 5.58.93 7.41.62.9 1.35 1.9 2.31 1.86.93-.04 1.28-.6 2.4-.6 1.12 0 1.44.6 2.42.58 1-.02 1.63-.91 2.24-1.81.71-1.03 1-2.04 1.02-2.09-.02-.01-1.96-.75-1.98-2.99zM9.75 3.55c.51-.62.86-1.48.76-2.34-.74.03-1.64.49-2.17 1.11-.47.55-.89 1.43-.78 2.27.83.06 1.68-.42 2.19-1.04z" />
    </svg>
  );
}

export function YouTubeBrandIcon(props: SVGProps<SVGSVGElement>) {
  return (
    <svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true" {...props}>
      <path d="M21.58 7.19a2.75 2.75 0 0 0-1.94-1.95C17.93 4.78 12 4.78 12 4.78s-5.93 0-7.64.46A2.75 2.75 0 0 0 2.42 7.2 28.8 28.8 0 0 0 2 12a28.8 28.8 0 0 0 .42 4.81 2.75 2.75 0 0 0 1.94 1.95c1.71.46 7.64.46 7.64.46s5.93 0 7.64-.46a2.75 2.75 0 0 0 1.94-1.95A28.8 28.8 0 0 0 22 12a28.8 28.8 0 0 0-.42-4.81ZM10 15.1V8.9l5.2 3.1-5.2 3.1Z" />
    </svg>
  );
}

export function SpotifyBrandIcon(props: SVGProps<SVGSVGElement>) {
  return (
    <svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true" {...props}>
      <path d="M12 2.25a9.75 9.75 0 1 0 0 19.5 9.75 9.75 0 0 0 0-19.5Zm4.48 14.07a.72.72 0 0 1-1 .24c-2.73-1.67-6.17-2.05-10.22-1.12a.72.72 0 1 1-.32-1.41c4.43-1.01 8.23-.58 11.3 1.3.34.21.45.65.24.99Zm1.2-2.66a.9.9 0 0 1-1.24.3c-3.13-1.92-7.9-2.48-11.6-1.36a.9.9 0 0 1-.52-1.72c4.23-1.28 9.48-.66 13.06 1.54.42.26.55.82.3 1.24Zm.1-2.77c-3.75-2.23-9.95-2.43-13.53-1.34a1.08 1.08 0 1 1-.63-2.06c4.11-1.25 10.95-1.01 15.27 1.56a1.08 1.08 0 0 1-1.11 1.84Z" />
    </svg>
  );
}

export function SoundCloudBrandIcon(props: SVGProps<SVGSVGElement>) {
  return (
    <svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true" {...props}>
      <path d="M18.2 10.5c-.38 0-.74.08-1.07.22a4.68 4.68 0 0 0-4.63-4.02c-.57 0-1.12.1-1.63.3-.2.08-.25.16-.25.32v8.88c0 .18.14.32.32.32h7.26a2.88 2.88 0 0 0 0-5.76v-.26Zm-8.82-2.32a.45.45 0 0 0-.45.45v7.44a.45.45 0 1 0 .9 0V8.63a.45.45 0 0 0-.45-.45Zm-1.85 1.36a.45.45 0 0 0-.45.45v6.08a.45.45 0 1 0 .9 0V9.99a.45.45 0 0 0-.45-.45Zm-1.85.82a.45.45 0 0 0-.45.45v5.26a.45.45 0 1 0 .9 0v-5.26a.45.45 0 0 0-.45-.45Zm-1.85 1.54a.45.45 0 0 0-.45.45v3.72a.45.45 0 1 0 .9 0v-3.72a.45.45 0 0 0-.45-.45Z" />
    </svg>
  );
}

/** Exact brand marks translated from NotchBrandAndStatusGlyphs.swift */
export function AntigravityGlyph({ size = 14 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" aria-hidden="true">
      <defs>
        <clipPath id="ntAgClip">
          <path d="M19.70 20.44C20.76 21.24 22.36 20.71 20.90 19.23C16.50 14.95 17.43 3.16 11.98 3.16C6.53 3.16 7.46 14.95 3.07 19.23C1.47 20.84 3.20 21.24 4.27 20.44C8.39 17.63 8.12 12.67 11.98 12.67C15.84 12.67 15.57 17.63 19.70 20.44Z" />
        </clipPath>
        <radialGradient id="ntAgG" cx="32%" cy="34%" r="28%">
          <stop offset="0%" stopColor="#34A853" stopOpacity="0.9" />
          <stop offset="100%" stopColor="#34A853" stopOpacity="0" />
        </radialGradient>
        <radialGradient id="ntAgY" cx="42%" cy="13%" r="28%">
          <stop offset="0%" stopColor="#FBC02D" />
          <stop offset="100%" stopColor="#FBC02D" stopOpacity="0" />
        </radialGradient>
        <radialGradient id="ntAgR" cx="67%" cy="19%" r="40%">
          <stop offset="0%" stopColor="#FA5246" stopOpacity="0.72" />
          <stop offset="100%" stopColor="#FA5246" stopOpacity="0" />
        </radialGradient>
      </defs>
      <g clipPath="url(#ntAgClip)">
        <rect width="24" height="24" fill="#3186FF" />
        <rect width="24" height="24" fill="url(#ntAgG)" />
        <rect width="24" height="24" fill="url(#ntAgY)" />
        <rect width="24" height="24" fill="url(#ntAgR)" />
      </g>
    </svg>
  );
}

export function ClaudeGlyph({ size = 14 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" aria-hidden="true">
      <g stroke="#D97757" strokeWidth="1.75" strokeLinecap="round">
        <line x1="12" y1="12" x2="21.2" y2="12" />
        <line x1="12" y1="12" x2="18.7" y2="15.6" />
        <line x1="12" y1="12" x2="16.6" y2="20.0" />
        <line x1="12" y1="12" x2="11.7" y2="19.6" />
        <line x1="12" y1="12" x2="7.4" y2="20.0" />
        <line x1="12" y1="12" x2="5.4" y2="15.8" />
        <line x1="12" y1="12" x2="2.8" y2="12" />
        <line x1="12" y1="12" x2="5.3" y2="8.4" />
        <line x1="12" y1="12" x2="7.4" y2="4.0" />
        <line x1="12" y1="12" x2="12.3" y2="4.4" />
        <line x1="12" y1="12" x2="16.6" y2="4.0" />
        <line x1="12" y1="12" x2="18.6" y2="8.2" />
      </g>
      <circle cx="12" cy="12" r="2.2" fill="#D97757" />
    </svg>
  );
}

export function CodexGlyph({ size = 14 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" aria-hidden="true">
      <g transform="translate(12,12)" stroke="#F5F5F7" strokeWidth="1.65" strokeLinecap="round" strokeLinejoin="round" fill="none">
        {[0, 60, 120, 180, 240, 300].map((deg) => (
          <path key={deg} d="M2.3 -1.33V4.95A3.55 3.55 0 0 1 -4.8 4.95L-4.8 2.35" transform={`rotate(${deg})`} />
        ))}
      </g>
    </svg>
  );
}

/** Shared NotchMorphShape SVG Bezier builder (mirrors NotchMorphShape.swift:23-87). */
export function buildNotchMorphPath(
  w: number,
  h: number,
  ear: number,
  tr: number,
  br: number,
  closeTop: boolean,
  inset = 0,
): string {
  const ty = inset;
  const by = Math.max(ty, h - inset);
  const innerH = Math.max(0, by - ty);
  const e = Math.min(Math.max(0, ear), w * 0.25, innerH * 0.45);
  const lx = e + inset;
  const rx = Math.max(lx, w - e - inset);
  const spanW = Math.max(0, rx - lx);
  const topR = Math.min(Math.max(0, tr), spanW * 0.5, innerH * 0.5);
  const botR = Math.min(Math.max(0, br), spanW * 0.5, Math.max(0, innerH - e - topR));

  const sX = lx + topR - e;
  const ltY = ty + e + topR;
  const reX = rx - topR + e;

  let d = `M ${sX.toFixed(2)} ${ty.toFixed(2)} `;
  if (e > 0.01 || topR > 0.01) {
    d += `C ${(lx + topR * 0.42 - e * 0.38).toFixed(2)} ${ty.toFixed(2)}, ${lx.toFixed(2)} ${(ty + e * 0.35 + topR * 0.42).toFixed(2)}, ${lx.toFixed(2)} ${ltY.toFixed(2)} `;
  }
  d += `L ${lx.toFixed(2)} ${(by - botR).toFixed(2)} `;
  if (botR > 0.01) {
    d += `C ${lx.toFixed(2)} ${(by - botR * 0.42).toFixed(2)}, ${(lx + botR * 0.42).toFixed(2)} ${by.toFixed(2)}, ${(lx + botR).toFixed(2)} ${by.toFixed(2)} `;
  }
  d += `L ${(rx - botR).toFixed(2)} ${by.toFixed(2)} `;
  if (botR > 0.01) {
    d += `C ${(rx - botR * 0.42).toFixed(2)} ${by.toFixed(2)}, ${rx.toFixed(2)} ${(by - botR * 0.42).toFixed(2)}, ${rx.toFixed(2)} ${(by - botR).toFixed(2)} `;
  }
  d += `L ${rx.toFixed(2)} ${ltY.toFixed(2)} `;
  if (e > 0.01 || topR > 0.01) {
    d += `C ${rx.toFixed(2)} ${(ty + e * 0.35 + topR * 0.42).toFixed(2)}, ${(rx - topR * 0.42 + e * 0.38).toFixed(2)} ${ty.toFixed(2)}, ${reX.toFixed(2)} ${ty.toFixed(2)} `;
  }
  return closeTop || tr > 0.5 ? `${d}Z` : d;
}

export type HudTab = "overview" | "music" | "focus" | "agents" | "custom";
export type HudShape = "notch" | "pill";

export interface MorphMetrics {
  w: number;
  h: number;
  ear: number;
  tr: number;
  br: number;
  topOffset: number;
  padTop: number;
  padH: number;
  padBot: number;
  camOpacity: number;
}

export const HUD_RIM_COLORS: Record<HudTab, string> = {
  overview: "rgba(255,255,255,0.16)",
  music: "rgba(48,209,88,0.34)",
  focus: "rgba(255,159,10,0.40)",
  agents: "rgba(90,200,250,0.38)",
  custom: "rgba(48,209,88,0.40)",
};

export function cubicBezierY(x: number, x1: number, y1: number, x2: number, y2: number): number {
  let t = x;
  for (let i = 0; i < 6; i++) {
    const cx = 3 * t * (1 - t) * (1 - t) * x1 + 3 * t * t * (1 - t) * x2 + t * t * t;
    const dx = 3 * (1 - t) * (1 - t) * x1 + 6 * t * (1 - t) * (x2 - x1) + 3 * t * t * (1 - x2);
    if (Math.abs(dx) < 1e-5) break;
    t = Math.min(1, Math.max(0, t - (cx - x) / dx));
  }
  return 3 * t * (1 - t) * (1 - t) * y1 + 3 * t * t * (1 - t) * y2 + t * t * t;
}

export function getHudTargetMetrics(tab: HudTab, shape: HudShape, collapsed: boolean): MorphMetrics {
  const isPill = shape === "pill";
  if (collapsed) {
    return {
      w: isPill ? 210 : 236,
      h: isPill ? 34 : 32,
      ear: isPill ? 0 : 7,
      tr: isPill ? 17 : 0,
      br: isPill ? 17 : 10,
      topOffset: isPill ? 10 : 0,
      padTop: 0,
      padH: isPill ? 14 : 20,
      padBot: 0,
      camOpacity: isPill ? 0 : 1,
    };
  }
  if (tab === "overview") {
    return {
      w: 744,
      h: 232,
      ear: isPill ? 0 : 11,
      tr: isPill ? 22 : 0,
      br: isPill ? 22 : 24,
      topOffset: isPill ? 10 : 0,
      padTop: isPill ? 10 : 6,
      padH: 24,
      padBot: 14,
      camOpacity: isPill ? 0 : 1,
    };
  }
  const heights: Record<Exclude<HudTab, "overview">, number> = {
    music: 238,
    focus: 238,
    agents: 232,
    custom: 214,
  };
  return {
    w: 454,
    h: heights[tab] - (isPill ? 26 : 0),
    ear: isPill ? 0 : 11,
    tr: isPill ? 22 : 0,
    br: isPill ? 22 : 24,
    topOffset: isPill ? 10 : 0,
    padTop: isPill ? 12 : 38,
    padH: 26,
    padBot: 16,
    camOpacity: isPill ? 0 : 1,
  };
}
