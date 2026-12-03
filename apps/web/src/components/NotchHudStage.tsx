"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { Code2, LayoutGrid, Music, Plus, Sparkles, Timer } from "lucide-react";
import {
  AppleLogo,
  HUD_RIM_COLORS,
  buildNotchMorphPath,
  cubicBezierY,
  getHudTargetMetrics,
  type HudShape,
  type HudTab,
  type MorphMetrics,
} from "./BrandIcons";
import { MacBookMockup } from "./MacBookMockup";
import { useNotch } from "./NotchContext";
import {
  EqBars,
  HudAgentsStage,
  HudCustomStage,
  HudFocusStage,
  HudMusicStage,
  HudOverviewGrid,
} from "./NotchHudViews";

export type { HudTab };

const INITIAL_METRICS = getHudTargetMetrics("overview", "notch", false);
const INITIAL_FILL = buildNotchMorphPath(INITIAL_METRICS.w, INITIAL_METRICS.h, INITIAL_METRICS.ear, INITIAL_METRICS.tr, INITIAL_METRICS.br, true, 0);
const INITIAL_STROKE = buildNotchMorphPath(INITIAL_METRICS.w, INITIAL_METRICS.h, INITIAL_METRICS.ear, INITIAL_METRICS.tr, INITIAL_METRICS.br, false, 0.5);

export function NotchHudStage({
  activeTab,
  onTabChange,
}: {
  activeTab: HudTab;
  onTabChange: (tab: HudTab) => void;
}) {
  const { currentTrack, isPlaying, togglePlay, nextTrack, prevTrack, progress } = useNotch();
  const [hudShape, setHudShape] = useState<HudShape>("notch");
  const [isCollapsed, setIsCollapsed] = useState(false);
  const [focusSec, setFocusSec] = useState(1500);
  const [focusTotal, setFocusTotal] = useState(1500);
  const [focusRunning, setFocusRunning] = useState(false);
  const [customIdx, setCustomIdx] = useState(0);

  const shellRef = useRef<HTMLDivElement | null>(null);
  const clipRef = useRef<HTMLDivElement | null>(null);
  const svgRef = useRef<SVGSVGElement | null>(null);
  const fillRef = useRef<SVGPathElement | null>(null);
  const strokeRef = useRef<SVGPathElement | null>(null);
  const camRef = useRef<HTMLDivElement | null>(null);
  const curMetricsRef = useRef<MorphMetrics>(INITIAL_METRICS);
  const rafRef = useRef<number>(0);

  useEffect(() => {
    if (!focusRunning) return;
    const id = setInterval(() => {
      setFocusSec((prev) => (prev > 1 ? prev - 1 : 0));
    }, 1000);
    return () => clearInterval(id);
  }, [focusRunning]);

  const applyMetrics = useCallback(
    (m: MorphMetrics) => {
      if (shellRef.current) {
        shellRef.current.style.width = `${m.w.toFixed(2)}px`;
        shellRef.current.style.height = `${m.h.toFixed(2)}px`;
        shellRef.current.style.top = `${m.topOffset.toFixed(2)}px`;
      }
      if (clipRef.current) {
        clipRef.current.style.padding = `${m.padTop.toFixed(2)}px ${m.padH.toFixed(2)}px ${m.padBot.toFixed(2)}px`;
      }
      if (camRef.current) {
        camRef.current.style.opacity = m.camOpacity.toFixed(3);
      }
      if (svgRef.current && fillRef.current && strokeRef.current) {
        svgRef.current.setAttribute("viewBox", `0 0 ${m.w.toFixed(2)} ${m.h.toFixed(2)}`);
        fillRef.current.setAttribute("d", buildNotchMorphPath(m.w, m.h, m.ear, m.tr, m.br, true, 0));
        strokeRef.current.setAttribute("d", buildNotchMorphPath(m.w, m.h, m.ear, m.tr, m.br, m.tr > 0.5, 0.5));
        const rim = isCollapsed
          ? hudShape === "pill"
            ? "rgba(255,255,255,0.14)"
            : "rgba(255,255,255,0.06)"
          : HUD_RIM_COLORS[activeTab];
        strokeRef.current.setAttribute("stroke", rim);
      }
    },
    [activeTab, hudShape, isCollapsed],
  );

  useEffect(() => {
    const target = getHudTargetMetrics(activeTab, hudShape, isCollapsed);
    const cur = curMetricsRef.current;
    const reduced =
      typeof window !== "undefined" && window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    if (reduced || (cur.w === target.w && cur.h === target.h && cur.ear === target.ear && cur.topOffset === target.topOffset)) {
      curMetricsRef.current = { ...target };
      applyMetrics(target);
      return;
    }

    const startM = { ...cur };
    const startT = performance.now();
    const dur = isCollapsed ? 440 : 500;
    if (rafRef.current) cancelAnimationFrame(rafRef.current);

    const step = (now: number) => {
      const raw = Math.min(1, (now - startT) / dur);
      const p = cubicBezierY(raw, 0.22, 1, 0.36, 1);
      const next: MorphMetrics = {
        w: startM.w + (target.w - startM.w) * p,
        h: startM.h + (target.h - startM.h) * p,
        ear: startM.ear + (target.ear - startM.ear) * p,
        tr: startM.tr + (target.tr - startM.tr) * p,
        br: startM.br + (target.br - startM.br) * p,
        topOffset: startM.topOffset + (target.topOffset - startM.topOffset) * p,
        padTop: startM.padTop + (target.padTop - startM.padTop) * p,
        padH: startM.padH + (target.padH - startM.padH) * p,
        padBot: startM.padBot + (target.padBot - startM.padBot) * p,
        camOpacity: startM.camOpacity + (target.camOpacity - startM.camOpacity) * p,
      };
      curMetricsRef.current = next;
      applyMetrics(next);
      if (raw < 1) rafRef.current = requestAnimationFrame(step);
      else rafRef.current = 0;
    };
    rafRef.current = requestAnimationFrame(step);
    return () => {
      if (rafRef.current) cancelAnimationFrame(rafRef.current);
    };
  }, [activeTab, hudShape, isCollapsed, applyMetrics]);

  const selectTab = (tab: HudTab) => {
    setIsCollapsed(false);
    onTabChange(tab);
  };

  const addFocus5m = () => {
    setFocusSec((s) => {
      const n = s + 300;
      setFocusTotal((t) => Math.max(t, n));
      return n;
    });
  };

  return (
    <div className="w-full min-w-0">
      <MacBookMockup>
        <img
          src="/hero-daylight.jpg"
          alt="macOS desktop backdrop"
          className="pointer-events-none absolute inset-0 h-full w-full object-cover object-[center_42%]"
        />

        <div className="relative z-10 flex h-8 items-center justify-between bg-[#f6f7fa]/[0.42] px-5.5 text-[13.5px] font-medium text-[#111114] backdrop-blur-[26px]">
          <div className="flex items-center gap-4.5">
            <AppleLogo className="h-[15px] w-[13px]" />
            <span className="font-bold">Finder</span>
            <span className="opacity-85">File</span>
            <span className="opacity-85">Edit</span>
            <span className="opacity-85">View</span>
          </div>
          <div className="font-mono-tabular flex items-center gap-4 text-[12.5px]">
            <span className="font-semibold">94%</span>
            <span>Thu 7:02 PM</span>
          </div>
        </div>

        <div
          ref={camRef}
          className="pointer-events-none absolute top-0 left-1/2 z-40 flex h-8 w-[136px] -translate-x-1/2 items-center justify-center rounded-b-[10px] bg-black"
        >
          <div className="h-[11px] w-[11px] rounded-full border border-white/15 bg-[radial-gradient(circle_at_36%_34%,#31426d_0%,#090b10_72%)]" />
        </div>

        <div
          ref={shellRef}
          style={{ width: INITIAL_METRICS.w, height: INITIAL_METRICS.h, top: INITIAL_METRICS.topOffset }}
          className="pointer-events-auto absolute top-0 left-1/2 z-30 -translate-x-1/2 overflow-visible"
        >
          <svg
            ref={svgRef}
            viewBox={`0 0 ${INITIAL_METRICS.w} ${INITIAL_METRICS.h}`}
            className="pointer-events-none absolute inset-0 h-full w-full overflow-visible"
            aria-hidden="true"
          >
            <defs>
              <filter id="hudMockShadow" x="-15%" y="-10%" width="130%" height="145%">
                <feDropShadow dx="0" dy="12" stdDeviation="16" floodColor="#000000" floodOpacity="0.50" />
              </filter>
            </defs>
            <path ref={fillRef} d={INITIAL_FILL} fill="#000000" filter="url(#hudMockShadow)" />
            <path ref={strokeRef} d={INITIAL_STROKE} fill="none" stroke={HUD_RIM_COLORS.overview} strokeWidth="1" strokeLinecap="round" />
          </svg>

          <div
            ref={clipRef}
            style={{ padding: `${INITIAL_METRICS.padTop}px ${INITIAL_METRICS.padH}px ${INITIAL_METRICS.padBot}px` }}
            className={`relative z-10 flex h-full w-full flex-col overflow-hidden text-[#ededef] ${
              isCollapsed ? "justify-center" : "justify-start"
            }`}
          >
            {isCollapsed ? (
              <button
                type="button"
                onClick={() => selectTab("overview")}
                className="silk-swap flex h-8 w-full cursor-pointer items-center justify-between"
              >
                <img src={currentTrack.cover} alt="" className="h-[18px] w-[18px] shrink-0 rounded-[4px] object-cover" />
                {hudShape === "pill" ? (
                  <span className="mx-2 truncate text-[11px] font-medium text-[#ededef]">{currentTrack.title}</span>
                ) : (
                  <span className="w-[118px] shrink-0" />
                )}
                <EqBars playing={isPlaying} />
              </button>
            ) : (
              <>
                <div className="mb-2.5 flex h-[30px] w-full shrink-0 items-center justify-between gap-2.5">
                  <button
                    type="button"
                    onClick={() => selectTab("overview")}
                    className={`apple-press inline-flex h-7 cursor-pointer items-center gap-1.5 rounded-[9px] border text-[12px] font-semibold transition-all duration-300 ${
                      activeTab === "overview"
                        ? "border-white/20 bg-white/[0.18] px-[11px] text-white"
                        : "border-white/[0.09] bg-white/[0.08] px-[9px] text-[#8e8e93] hover:text-[#ededef]"
                    }`}
                  >
                    <LayoutGrid className="h-[11px] w-[11px]" />
                    {activeTab === "overview" && <span>Overview</span>}
                  </button>

                  <div className="flex items-center gap-[7px]">
                    <div className="inline-flex items-center gap-[3px] rounded-[10px] border border-white/[0.09] bg-white/[0.08] p-[2.5px]">
                      {(
                        [
                          { id: "music", label: "Music", Icon: Music },
                          { id: "focus", label: "Focus", Icon: Timer },
                          { id: "agents", label: "Agents", Icon: Sparkles },
                          { id: "custom", label: "Deploy", Icon: Code2, tint: "#30d158" },
                        ] as const
                      ).map(({ id, label, Icon, ...rest }) => {
                        const isActive = activeTab === id;
                        return (
                          <button
                            key={id}
                            type="button"
                            onClick={() => selectTab(id)}
                            className={`apple-press inline-flex h-6 cursor-pointer items-center gap-1.5 rounded-[7.5px] px-2 text-[11.5px] transition-all duration-200 ${
                              isActive
                                ? "bg-white/[0.18] font-semibold text-white"
                                : "font-medium text-[#8e8e93] hover:text-[#ededef]"
                            }`}
                          >
                            <Icon className="h-[11px] w-[11px]" style={"tint" in rest ? { color: rest.tint } : undefined} />
                            {isActive && <span>{label}</span>}
                          </button>
                        );
                      })}
                    </div>
                    <button
                      type="button"
                      onClick={() => selectTab("custom")}
                      aria-label="Browse or add custom plugin"
                      className="apple-press inline-flex h-[26px] w-[26px] cursor-pointer items-center justify-center rounded-full bg-white/[0.08] text-[#8e8e93] hover:bg-white/[0.16] hover:text-white"
                    >
                      <Plus className="h-[11px] w-[11px]" />
                    </button>
                  </div>
                </div>

                <div className="flex flex-1 flex-col items-center">
                  {activeTab === "overview" && (
                    <HudOverviewGrid
                      currentTrack={currentTrack}
                      isPlaying={isPlaying}
                      progress={progress}
                      focusSec={focusSec}
                      focusRunning={focusRunning}
                      customIdx={customIdx}
                      onSelectTab={selectTab}
                      onTogglePlay={togglePlay}
                      onPrev={prevTrack}
                      onNext={nextTrack}
                      onAddFocus={addFocus5m}
                      onToggleFocus={() => setFocusRunning((r) => !r)}
                    />
                  )}
                  {activeTab === "music" && (
                    <HudMusicStage
                      currentTrack={currentTrack}
                      isPlaying={isPlaying}
                      progress={progress}
                      onCollapse={() => setIsCollapsed(true)}
                      onTogglePlay={togglePlay}
                      onPrev={prevTrack}
                      onNext={nextTrack}
                    />
                  )}
                  {activeTab === "focus" && (
                    <HudFocusStage
                      focusSec={focusSec}
                      focusTotal={focusTotal}
                      focusRunning={focusRunning}
                      onAdd={addFocus5m}
                      onReset={() => {
                        setFocusSec(focusTotal);
                        setFocusRunning(false);
                      }}
                      onToggle={() => setFocusRunning((r) => !r)}
                      onPreset={(m) => {
                        setFocusTotal(m * 60);
                        setFocusSec(m * 60);
                        setFocusRunning(false);
                      }}
                    />
                  )}
                  {activeTab === "agents" && <HudAgentsStage />}
                  {activeTab === "custom" && <HudCustomStage customIdx={customIdx} onSelectIdx={setCustomIdx} />}
                </div>
              </>
            )}
          </div>
        </div>

        <div className="absolute bottom-4 left-1/2 z-15 flex -translate-x-1/2 items-center gap-2.5 rounded-[22px] border border-white/25 bg-white/25 px-3 py-2 shadow-[0_12px_32px_rgba(0,0,0,0.22)] backdrop-blur-[26px]">
          <div className="flex h-12 w-12 items-center justify-center rounded-[12px] bg-gradient-to-b from-[#52b6ff] to-[#1f77f5]">
            <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="#ffffff" strokeWidth="1.8" strokeLinecap="round" aria-hidden="true">
              <path d="M8 9v1M16 9v1M7.5 15.5c1.5 1.5 7.5 1.5 9 0" />
            </svg>
          </div>
          <div className="flex h-12 w-12 items-center justify-center rounded-[12px] bg-gradient-to-b from-[#f9f9fb] to-[#dcdde3]">
            <svg width="26" height="26" viewBox="0 0 24 24" fill="none" aria-hidden="true">
              <circle cx="12" cy="12" r="9.5" fill="#0a84ff" />
              <polygon points="15.5,8.5 13.4,13.4 8.5,15.5 10.6,10.6" fill="#ffffff" />
            </svg>
          </div>
          <div className="flex h-12 w-12 items-center justify-center rounded-[12px] bg-gradient-to-b from-[#2c2c32] to-[#141418]">
            <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#ededef" strokeWidth="2" strokeLinecap="round" aria-hidden="true">
              <polyline points="6 9 10 13 6 17" />
              <line x1="12" y1="17" x2="18" y2="17" />
            </svg>
          </div>
          <div className="mx-1 h-7.5 w-px bg-white/25" />
          <button
            type="button"
            onClick={() => selectTab("overview")}
            title="Open NotchThing Overview"
            className="apple-press h-12 w-12 cursor-pointer overflow-hidden rounded-[12px]"
          >
            <img src="/app-icon.svg" alt="NotchThing" className="h-full w-full object-cover" />
          </button>
        </div>
      </MacBookMockup>

      <div className="mt-3.5 flex flex-wrap items-center justify-center gap-2.5">
        <div className="inline-flex gap-0.5 rounded-full bg-black/[0.06] p-[3px]">
          <button
            type="button"
            onClick={() => selectTab("overview")}
            className={`apple-press cursor-pointer rounded-full px-3 py-1.5 text-[12px] font-semibold ${
              !isCollapsed && activeTab === "overview" ? "bg-white text-[#171717] shadow-[0_1px_3px_rgba(0,0,0,0.08)]" : "text-[#525252]"
            }`}
          >
            Overview
          </button>
          <button
            type="button"
            onClick={() => selectTab(activeTab === "overview" ? "music" : activeTab)}
            className={`apple-press cursor-pointer rounded-full px-3 py-1.5 text-[12px] font-semibold ${
              !isCollapsed && activeTab !== "overview" ? "bg-white text-[#171717] shadow-[0_1px_3px_rgba(0,0,0,0.08)]" : "text-[#525252]"
            }`}
          >
            Single Tab
          </button>
          <button
            type="button"
            onClick={() => setIsCollapsed(true)}
            className={`apple-press cursor-pointer rounded-full px-3 py-1.5 text-[12px] font-semibold ${
              isCollapsed ? "bg-white text-[#171717] shadow-[0_1px_3px_rgba(0,0,0,0.08)]" : "text-[#525252]"
            }`}
          >
            Collapsed
          </button>
        </div>

        <div className="inline-flex gap-0.5 rounded-full bg-black/[0.06] p-[3px]">
          <button
            type="button"
            onClick={() => setHudShape("notch")}
            className={`apple-press cursor-pointer rounded-full px-3 py-1.5 text-[12px] font-semibold ${
              hudShape === "notch" ? "bg-white text-[#171717] shadow-[0_1px_3px_rgba(0,0,0,0.08)]" : "text-[#525252]"
            }`}
          >
            Hardware Notch
          </button>
          <button
            type="button"
            onClick={() => setHudShape("pill")}
            className={`apple-press cursor-pointer rounded-full px-3 py-1.5 text-[12px] font-semibold ${
              hudShape === "pill" ? "bg-white text-[#171717] shadow-[0_1px_3px_rgba(0,0,0,0.08)]" : "text-[#525252]"
            }`}
          >
            Floating Pill
          </button>
        </div>
      </div>
    </div>
  );
}
