"use client";

import { useRef, useState } from "react";
import {
  ChevronUp,
  Headphones,
  Heart,
  List,
  MessageSquare,
  Pause,
  Play,
  RotateCcw,
  SkipBack,
  SkipForward,
} from "lucide-react";
import { AntigravityGlyph, ClaudeGlyph, CodexGlyph } from "./BrandIcons";
import type { DemoTrack } from "@/lib/constants";

export const CUSTOM_WIDGETS = [
  { name: "Deploy CI", badge: "plugin.js · 22 lines", status: "main · passing", color: "#30d158", metric: "14s", sub: "Production build live on Vercel" },
  { name: "GitHub PRs", badge: "community · MIT", status: "2 ready for review", color: "#0a84ff", metric: "#142", sub: "feat(web): sync latest release" },
  { name: "Linear Inbox", badge: "AI-generated · MCP", status: "3 assigned today", color: "#bf5af2", metric: "ENG-48", sub: "Polish notch blur-dissolve" },
];

export function formatMMSS(sec: number) {
  const s = Math.max(0, Math.floor(sec));
  return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`;
}

export function EqBars({ playing }: { playing: boolean }) {
  return (
    <span className="flex h-3 items-center gap-[2.5px]">
      {[0, 1, 2, 3].map((i) => (
        <span
          key={i}
          className={`w-[2.5px] rounded-full bg-[#30d158] ${playing ? "eq-bar h-full" : "h-[32%] opacity-45"}`}
        />
      ))}
    </span>
  );
}

interface OverviewProps {
  currentTrack: DemoTrack;
  isPlaying: boolean;
  progress: number;
  focusSec: number;
  focusRunning: boolean;
  customIdx: number;
  onSelectTab: (tab: "music" | "focus" | "agents" | "custom") => void;
  onTogglePlay: () => void;
  onPrev: () => void;
  onNext: () => void;
  onAddFocus: () => void;
  onToggleFocus: () => void;
}

export function HudOverviewGrid({
  currentTrack,
  isPlaying,
  progress,
  focusSec,
  focusRunning,
  customIdx,
  onSelectTab,
  onTogglePlay,
  onPrev,
  onNext,
  onAddFocus,
  onToggleFocus,
}: OverviewProps) {
  const w = CUSTOM_WIDGETS[customIdx];
  return (
    <div className="silk-swap studio-grid grid w-[696px] grid-cols-[1.38fr_1fr_1fr_1fr] gap-[9px]">
      <div
        onClick={() => onSelectTab("music")}
        className="studio-card flex h-[172px] cursor-pointer flex-col justify-between overflow-hidden rounded-[16px] border-[0.5px] border-white/[0.09] bg-[#0c0c0e] p-[13px] text-left transition-all duration-200 hover:-translate-y-0.5 hover:scale-[1.01] hover:border-white/[0.22] hover:bg-[#121216]"
      >
        <div className="flex items-center justify-between text-[11px] font-semibold text-[#ededef]">
          <span>Now Playing</span>
          <EqBars playing={isPlaying} />
        </div>
        <div className="flex items-center gap-[9px]">
          <img src={currentTrack.cover} alt="" className="h-10 w-10 shrink-0 rounded-[9px] object-cover" />
          <div className="min-w-0">
            <div className="truncate text-[12px] font-semibold text-[#ededef]">{currentTrack.title}</div>
            <div className="truncate text-[10.5px] text-[#8e8e93]">{currentTrack.artist} · {currentTrack.source}</div>
          </div>
        </div>
        <div className="h-1 w-full overflow-hidden rounded-full bg-white/[0.12]">
          <div className="h-full rounded-full bg-[#30d158] shadow-[0_0_6px_rgba(48,209,88,0.45)]" style={{ width: `${Math.round(progress * 100)}%` }} />
        </div>
        <div className="flex items-center justify-center gap-3">
          <button type="button" onClick={(e) => { e.stopPropagation(); onPrev(); }} className="text-[#8e8e93] hover:text-white" aria-label="Previous">
            <SkipBack className="h-3 w-3 fill-current" />
          </button>
          <button type="button" onClick={(e) => { e.stopPropagation(); onTogglePlay(); }} aria-label={isPlaying ? "Pause" : "Play"} className="apple-press inline-flex h-7 w-7 cursor-pointer items-center justify-center rounded-full bg-white text-black">
            {isPlaying ? <Pause className="h-3 w-3 fill-current" /> : <Play className="h-3 w-3 fill-current" />}
          </button>
          <button type="button" onClick={(e) => { e.stopPropagation(); onNext(); }} className="text-[#8e8e93] hover:text-white" aria-label="Next">
            <SkipForward className="h-3 w-3 fill-current" />
          </button>
        </div>
      </div>

      <div
        onClick={() => onSelectTab("focus")}
        className="studio-card flex h-[172px] cursor-pointer flex-col items-center justify-between overflow-hidden rounded-[16px] border-[0.5px] border-white/[0.09] bg-[#0c0c0e] p-[13px] transition-all duration-200 hover:-translate-y-0.5 hover:scale-[1.01] hover:border-white/[0.22] hover:bg-[#121216]"
      >
        <div className="flex w-full items-center justify-between text-[11px] font-semibold text-[#ededef]">
          <span>Focus</span>
          <span className="text-[9.5px] text-white/30">↗</span>
        </div>
        <div className="flex h-[68px] w-[68px] shrink-0 items-center justify-center rounded-full border-[4.5px] border-[#ff9f0a]/20 border-t-[#ff9f0a] border-r-[#ff9f0a]">
          <span className="font-mono-tabular text-[13px] font-bold text-white">{formatMMSS(focusSec)}</span>
        </div>
        <div className="flex gap-[5px]">
          <button type="button" onClick={(e) => { e.stopPropagation(); onAddFocus(); }} className="rounded-full bg-white/[0.12] px-[9px] py-[3px] text-[10px] font-semibold text-white">+5m</button>
          <button type="button" onClick={(e) => { e.stopPropagation(); onToggleFocus(); }} className="rounded-full bg-white px-2.5 py-[3px] text-[10px] font-semibold text-black">{focusRunning ? "Pause" : "Start"}</button>
        </div>
      </div>

      <div
        onClick={() => onSelectTab("agents")}
        className="studio-card flex h-[172px] cursor-pointer flex-col justify-between overflow-hidden rounded-[16px] border-[0.5px] border-white/[0.09] bg-[#0c0c0e] p-[13px] text-left transition-all duration-200 hover:-translate-y-0.5 hover:scale-[1.01] hover:border-white/[0.22] hover:bg-[#121216]"
      >
        <div className="flex items-center justify-between text-[11px] font-semibold text-[#ededef]">
          <span>Agents</span>
          <span className="font-mono-tabular text-[10px] text-[#30d158]">2 live</span>
        </div>
        <div className="flex flex-col gap-2 text-[11px]">
          <div className="flex items-center justify-between">
            <span className="inline-flex items-center gap-1.5 font-medium text-[#ededef]"><AntigravityGlyph size={14} /> Antigravity</span>
            <svg className="orbit-spin h-3 w-3" viewBox="0 0 24 24" fill="none">
              <circle cx="12" cy="12" r="9" stroke="rgba(255,255,255,0.16)" strokeWidth="2.5" />
              <path d="M12 3a9 9 0 0 1 9 9" stroke="#ffffff" strokeWidth="2.5" strokeLinecap="round" />
            </svg>
          </div>
          <div className="flex items-center justify-between text-[#a1a1aa]">
            <span className="inline-flex items-center gap-1.5 font-medium"><ClaudeGlyph size={14} /> Claude</span>
            <span className="text-[11px] text-[#30d158]">✓</span>
          </div>
          <div className="flex items-center justify-between text-[#71717a]">
            <span className="inline-flex items-center gap-1.5 font-medium"><CodexGlyph size={14} /> Codex</span>
            <span className="text-[11px] text-white/30">✓</span>
          </div>
        </div>
        <div className="text-[10px] text-[#8e8e93]">Live · Local MCP</div>
      </div>

      <div
        onClick={() => onSelectTab("custom")}
        className="studio-card flex h-[172px] cursor-pointer flex-col justify-between overflow-hidden rounded-[16px] border-[0.5px] border-[#30d158]/30 bg-[#0c0c0e] p-[13px] text-left transition-all duration-200 hover:-translate-y-0.5 hover:scale-[1.01] hover:border-[#30d158]/50 hover:bg-[#121216]"
      >
        <div className="flex items-center justify-between text-[11px] font-semibold">
          <span className="text-[#30d158]">{w.name}</span>
          <span className="font-mono-tabular text-[10px]" style={{ color: w.color }}>{w.metric}</span>
        </div>
        <div className="flex flex-col gap-1">
          <span className="text-[11px] font-medium text-[#ededef]">{w.status}</span>
          <span className="font-mono-tabular text-[9.5px] text-[#8e8e93]">{w.badge}</span>
        </div>
        <div>
          <span className="rounded-full bg-[#30d158]/[0.16] px-[9px] py-[3px] text-[10px] font-semibold text-[#30d158]">+ Custom JS</span>
        </div>
      </div>
    </div>
  );
}

export function HudMusicStage({
  currentTrack,
  isPlaying,
  progress,
  onCollapse,
  onTogglePlay,
  onPrev,
  onNext,
}: {
  currentTrack: DemoTrack;
  isPlaying: boolean;
  progress: number;
  onCollapse: () => void;
  onTogglePlay: () => void;
  onPrev: () => void;
  onNext: () => void;
}) {
  const [liked, setLiked] = useState(false);
  return (
    <div className="silk-swap flex w-[402px] flex-col gap-2.5">
      <div className="-mt-0.5 flex items-center justify-between text-[10.5px] text-[#8e8e93]">
        <span>{currentTrack.source}</span>
        <button type="button" onClick={onCollapse} aria-label="Collapse HUD" className="inline-flex h-[18px] w-[22px] cursor-pointer items-center justify-center text-[#8e8e93] hover:text-white">
          <ChevronUp className="h-3 w-3" />
        </button>
      </div>
      <div className="flex items-center gap-3.5">
        <img src={currentTrack.cover} alt="" className="h-16 w-16 shrink-0 rounded-[12px] object-cover" />
        <div className="min-w-0 flex-1">
          <div className="truncate text-[14px] font-semibold text-[#ededef]">{currentTrack.title}</div>
          <div className="mt-0.5 text-[12px] text-[#8e8e93]">{currentTrack.artist} · {currentTrack.source}</div>
        </div>
        <EqBars playing={isPlaying} />
      </div>
      <div className="font-mono-tabular mt-0.5 flex items-center gap-2.5 text-[10.5px] text-[#8e8e93]">
        <span>{formatMMSS(currentTrack.durationSeconds * progress)}</span>
        <div className="h-1 flex-1 overflow-hidden rounded-full bg-white/[0.12]">
          <div className="h-full rounded-full bg-[#ededef]" style={{ width: `${Math.round(progress * 100)}%` }} />
        </div>
        <span>{formatMMSS(currentTrack.durationSeconds)}</span>
      </div>
      <div className="mt-0.5 flex items-center justify-between">
        <div className="flex items-center gap-2 text-[#8e8e93]">
          <button type="button" onClick={onPrev} className="inline-flex h-7 w-7 cursor-pointer items-center justify-center rounded-full hover:bg-white/10 hover:text-white" aria-label="Previous"><SkipBack className="h-3.5 w-3.5 fill-current" /></button>
          <button type="button" onClick={onTogglePlay} className="inline-flex h-7 w-7 cursor-pointer items-center justify-center rounded-full text-[#ededef] hover:bg-white/10" aria-label={isPlaying ? "Pause" : "Play"}>{isPlaying ? <Pause className="h-4 w-4 fill-current" /> : <Play className="h-4 w-4 fill-current" />}</button>
          <button type="button" onClick={onNext} className="inline-flex h-7 w-7 cursor-pointer items-center justify-center rounded-full hover:bg-white/10 hover:text-white" aria-label="Next"><SkipForward className="h-3.5 w-3.5 fill-current" /></button>
        </div>
        <div className="flex items-center gap-1 text-[#8e8e93]">
          <button type="button" onClick={() => setLiked((v) => !v)} className={`inline-flex h-7 w-7 cursor-pointer items-center justify-center rounded-full hover:bg-white/10 ${liked ? "text-[#30d158]" : ""}`} aria-label="Favorite"><Heart className={`h-3.5 w-3.5 ${liked ? "fill-current" : ""}`} /></button>
          <span className="inline-flex h-7 w-7 items-center justify-center rounded-full"><MessageSquare className="h-3.5 w-3.5" /></span>
          <span className="inline-flex h-7 w-7 items-center justify-center rounded-full"><Headphones className="h-3.5 w-3.5" /></span>
          <span className="inline-flex h-7 w-7 items-center justify-center rounded-full"><List className="h-3.5 w-3.5" /></span>
        </div>
      </div>
    </div>
  );
}

export function HudFocusStage({
  focusSec,
  focusTotal,
  focusRunning,
  onAdd,
  onReset,
  onToggle,
  onPreset,
}: {
  focusSec: number;
  focusTotal: number;
  focusRunning: boolean;
  onAdd: () => void;
  onReset: () => void;
  onToggle: () => void;
  onPreset: (mins: number) => void;
}) {
  const resetRef = useRef<SVGSVGElement | null>(null);
  const pct = focusTotal > 0 ? Math.max(0, Math.min(1, focusSec / focusTotal)) : 1;
  const filled = Math.max(1, Math.round(pct * 41));
  const totalMins = Math.round(focusTotal / 60);

  return (
    <div className="silk-swap flex w-[402px] flex-col gap-3">
      <div className="flex items-center justify-between gap-3">
        <div>
          <span className="inline-flex items-center gap-1.5 rounded-full bg-[#ff9f0a]/[0.14] px-2 py-0.5 text-[10.5px] font-semibold text-[#ff9f0a]">
            <span className="h-[5.5px] w-[5.5px] rounded-full bg-[#ff9f0a]" />
            Deep Work
          </span>
          <div className="font-mono-tabular mt-1 text-[36px] leading-[1.05] font-semibold tracking-[-0.03em] text-[#ededef]">{formatMMSS(focusSec)}</div>
          <div className="mt-0.5 text-[11px] text-[#ff9f0a]">{focusRunning ? `Running · ${Math.ceil(focusSec / 60)}m left` : "Ready to start"}</div>
        </div>
        <div className="flex items-center gap-2">
          <button type="button" onClick={onAdd} className="apple-press inline-flex h-[38px] w-[38px] cursor-pointer items-center justify-center rounded-full bg-white/[0.09] text-[12px] font-semibold text-white/90 hover:scale-105 hover:bg-white/[0.17]">+5</button>
          <button
            type="button"
            onClick={() => {
              if (resetRef.current) {
                resetRef.current.classList.remove("spin-ccw");
                void resetRef.current.getBoundingClientRect();
                resetRef.current.classList.add("spin-ccw");
              }
              onReset();
            }}
            aria-label="Reset focus timer"
            className="apple-press inline-flex h-[38px] w-[38px] cursor-pointer items-center justify-center rounded-full bg-white/[0.09] text-white/90 hover:scale-105 hover:bg-white/[0.17]"
          >
            <RotateCcw ref={resetRef} className="h-3.5 w-3.5" />
          </button>
          <button
            type="button"
            onClick={onToggle}
            aria-label={focusRunning ? "Pause focus timer" : "Start focus timer"}
            className={`apple-press inline-flex h-[46px] w-[46px] cursor-pointer items-center justify-center rounded-full border transition-all ${focusRunning ? "border-[#ff9f0a] bg-[#ff9f0a] text-black shadow-[0_0_22px_rgba(255,159,10,0.45)]" : "border-[#ff9f0a]/45 bg-[#ff9f0a]/20 text-[#ff9f0a] hover:bg-[#ff9f0a]/30"}`}
          >
            {focusRunning ? <Pause className="h-3.5 w-3.5 fill-current" /> : <Play className="h-3.5 w-3.5 fill-current" />}
          </button>
        </div>
      </div>
      <div className="flex flex-col gap-1.5">
        <div className="flex h-5 items-end justify-between">
          {Array.from({ length: 41 }).map((_, idx) => {
            const major = idx % 5 === 0;
            const isFill = idx < filled;
            const lead = idx === filled - 1;
            return (
              <span
                key={idx}
                className="rounded-full"
                style={{
                  width: lead ? 2 : 1.5,
                  height: lead ? 19 : major ? 14 : 8,
                  background: lead ? "#ffffff" : isFill ? "#ff9f0a" : major ? "rgba(255,255,255,0.30)" : "rgba(255,255,255,0.16)",
                  boxShadow: lead ? "0 0 6px rgba(255,159,10,0.85)" : undefined,
                }}
              />
            );
          })}
        </div>
        <div className="flex justify-between text-[11px] font-semibold">
          {[15, 25, 45, 60].map((m) => (
            <button key={m} type="button" onClick={() => onPreset(m)} className={`cursor-pointer pb-0.5 ${totalMins === m ? "border-b-2 border-[#ff9f0a] text-[#ff9f0a]" : "text-white/40 hover:text-white/70"}`}>{m}m</button>
          ))}
        </div>
      </div>
    </div>
  );
}

export function HudAgentsStage() {
  const [mode, setMode] = useState<"live" | "usage">("live");
  const [expanded, setExpanded] = useState<"ag" | "claude" | null>(null);
  return (
    <div className="silk-swap flex w-[402px] flex-col gap-2">
      <div className="mb-0.5 flex items-center justify-between">
        <span className="text-[12px] font-semibold text-[#ededef]">AI Agents</span>
        <div className="inline-flex gap-1">
          {(["live", "usage"] as const).map((m) => (
            <button key={m} type="button" onClick={() => setMode(m)} className={`cursor-pointer rounded-full px-2.5 py-[3px] text-[10.5px] font-semibold capitalize ${mode === m ? "bg-white text-black" : "bg-white/10 text-[#8e8e93]"}`}>{m}</button>
          ))}
        </div>
      </div>
      {mode === "live" ? (
        <>
          {[
            { id: "ag" as const, name: "Antigravity", sub: "notchthing", detail: "MCP · 127.0.0.1:41920 · Working", glyph: <AntigravityGlyph size={14} />, live: true },
            { id: "claude" as const, name: "Claude Code", sub: "39 tests passed", detail: "Pro · ~/github/notchthing · Done", glyph: <ClaudeGlyph size={14} />, live: false },
          ].map((row) => {
            const open = expanded === row.id;
            return (
              <button key={row.id} type="button" onClick={() => setExpanded(open ? null : row.id)} className={`group w-full cursor-pointer rounded-[10px] px-2.5 py-2 text-left transition-colors duration-300 hover:bg-white/[0.065] ${open ? "bg-white/[0.065]" : ""}`}>
                <div className="flex items-center justify-between text-[12.5px]">
                  <span className="inline-flex items-center gap-[7px]">{row.glyph}<span className="font-semibold text-[#ededef]">{row.name}</span><span className="text-[11px] text-[#8e8e93]">{row.sub}</span></span>
                  <div className="relative flex h-[22px] min-w-[100px] items-center justify-end">
                    <span className="transition-all duration-300 group-hover:-translate-x-1 group-hover:opacity-0 group-hover:blur-[2px]">
                      {row.live ? <svg className="orbit-spin h-3.5 w-3.5" viewBox="0 0 24 24" fill="none"><circle cx="12" cy="12" r="9" stroke="rgba(255,255,255,0.16)" strokeWidth="2.5" /><path d="M12 3a9 9 0 0 1 9 9" stroke="#ffffff" strokeWidth="2.5" strokeLinecap="round" /></svg> : <span className="text-[12px] text-[#30d158]">✓</span>}
                    </span>
                    <span className="pointer-events-none absolute right-0 flex items-center gap-1 opacity-0 blur-[3px] transition-all duration-300 group-hover:opacity-100 group-hover:blur-0">
                      <span className="rounded-full bg-white/[0.12] px-2 py-0.5 text-[10.5px] font-medium text-white">Activity</span>
                      <span className="rounded-full bg-white/[0.12] px-2 py-0.5 text-[10.5px] font-medium text-white">›</span>
                    </span>
                  </div>
                </div>
                {open && <div className="font-mono-tabular mt-1.5 border-t border-white/[0.08] pt-1.5 text-[11px] text-[#8e8e93]">{row.detail}</div>}
              </button>
            );
          })}
        </>
      ) : (
        <div className="flex flex-col gap-2 py-1">
          {[
            { name: "Claude Code", pct: 38, label: "38% · 4h 12m left", color: "#ff9f0a", glyph: <ClaudeGlyph size={14} /> },
            { name: "Codex", pct: 19, label: "19% · 5h window", color: "#30d158", glyph: <CodexGlyph size={14} /> },
          ].map((u) => (
            <div key={u.name} className="rounded-[10px] bg-white/[0.06] px-3 py-2">
              <div className="mb-1.5 flex justify-between text-[11.5px]">
                <span className="inline-flex items-center gap-1.5 font-semibold text-[#ededef]">{u.glyph} {u.name}</span>
                <span className="font-mono-tabular text-[11px]" style={{ color: u.color }}>{u.label}</span>
              </div>
              <div className="h-1 rounded-full bg-white/10"><div className="h-full rounded-full" style={{ width: `${u.pct}%`, background: u.color }} /></div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

export function HudCustomStage({ customIdx, onSelectIdx }: { customIdx: number; onSelectIdx: (i: number) => void }) {
  const w = CUSTOM_WIDGETS[customIdx];
  return (
    <div className="silk-swap flex w-[402px] flex-col gap-3">
      <div className="flex items-center justify-between gap-3">
        <div className="min-w-0">
          <div className="flex items-center gap-1.5">
            <span className="h-[7px] w-[7px] rounded-full" style={{ background: w.color }} />
            <span className="text-[14px] font-semibold text-[#ededef]">{w.name}</span>
            <span className="font-mono-tabular rounded-full bg-white/[0.08] px-2 py-0.5 text-[10px] text-[#8e8e93]">{w.badge}</span>
          </div>
          <div className="mt-1 truncate text-[12px] text-[#8e8e93]">{w.sub}</div>
        </div>
        <div className="shrink-0 text-right">
          <div className="font-mono-tabular text-[20px] font-bold" style={{ color: w.color }}>{w.metric}</div>
          <div className="text-[10px] text-[#8e8e93]">{w.status}</div>
        </div>
      </div>
      <div className="flex items-center justify-between border-t border-white/[0.08] pt-2.5">
        <div className="flex gap-1.5">
          {CUSTOM_WIDGETS.map((cw, idx) => (
            <button key={cw.name} type="button" onClick={() => onSelectIdx(idx)} className={`apple-press cursor-pointer rounded-full px-2.5 py-1 text-[10.5px] font-semibold ${idx === customIdx ? "bg-white/[0.18] text-white" : "bg-white/[0.06] text-[#8e8e93]"}`}>{cw.name}</button>
          ))}
        </div>
        <span className="font-mono-tabular text-[10px] text-[#30d158]">Open Source</span>
      </div>
    </div>
  );
}
