"use client";

import { createContext, useCallback, useContext, useEffect, useLayoutEffect, useRef, useState, type ReactNode } from "react";
import { AnimatePresence, motion, useReducedMotion } from "motion/react";
import { Glyph, glyphPaths } from "@/components/plugins/PluginGlyphs";

const AMBER = "#FF9F0A";
const HOLD = 2400;
const mono = "font-mono-tabular text-[11px] font-medium";

/** `ui.badge(label, { color, pulse })` as the app draws it: coloured dot, white label, 8% capsule. */
function Badge({ label, dot, pulse }: { label: string; dot: string; pulse?: boolean }) {
  return (
    <span className="inline-flex items-center gap-[5px] rounded-full bg-white/[.08] px-2 py-[3px] text-[11px] font-medium text-white/90">
      <span className={`size-[6px] rounded-full ${pulse ? "notch-pulse" : ""}`} style={{ background: dot, color: dot }} />
      {label}
    </span>
  );
}

type Style = "notch" | "pill";

/**
 * Each wheel word and the collapsed render its plugin draws (`plugins/*\/plugin.js` collapsed slots,
 * sizes from the app). Music and Notes show the pill, the rest the notch, so visitors see both styles.
 */
const STATES: Array<{ word: string; name: string; style: Style; left: ReactNode; title?: ReactNode; right?: ReactNode }> = [
  {
    word: "music.",
    name: "Music Stash",
    style: "pill",
    left: <img src="/covers/lofi-study.jpg" alt="" className="size-[18px] rounded-[4px] object-cover" />,
    title: <span className="text-[11.5px] text-[#EDEDEF]">Weightless</span>,
    right: <span className="notch-eq" aria-hidden="true"><i /><i /><i /><i /></span>,
  },
  {
    word: "focus.",
    name: "Focus Timer",
    style: "notch",
    left: <span className="inline-flex" style={{ color: AMBER }}><Glyph size={13}>{glyphPaths.timer}</Glyph></span>,
    right: <span className={mono} style={{ color: AMBER }}>24:59</span>,
  },
  {
    word: "AI agents.",
    name: "AI Agent Monitor",
    style: "notch",
    left: <Badge label="Claude Code" dot={AMBER} pulse />,
    right: <span className="notch-sonar" aria-hidden="true" />,
  },
  {
    word: "notes.",
    name: "Quick Notes",
    style: "pill",
    left: <span className="inline-flex" style={{ color: AMBER }}><Glyph size={11}>{glyphPaths.note}</Glyph></span>,
    right: <span className={`${mono} text-[#8E8E93]`}>6 notes</span>,
  },
  {
    word: "your own plugin.",
    name: "your own plugin",
    style: "notch",
    left: <Badge label="My plugin" dot="#0A84FF" />,
    right: <span className={`${mono} text-[#EDEDEF]`}>hello</span>,
  },
];

/** `NotchMorphShape` metrics: notch hangs flush (7pt ears, 12pt bottom radius, 166pt camera gap); pill floats 6pt down. */
const SHAPE: Record<Style, { top: number; height: number; radius: string; pad: number; gap: number; shadow: string }> = {
  notch: { top: 0, height: 32, radius: "0 0 12px 12px", pad: 19, gap: 10, shadow: "0 0 0 rgba(0,0,0,0)" },
  pill: { top: 6, height: 30, radius: "15px", pad: 12, gap: 8, shadow: "0 8px 24px rgba(0,0,0,.28)" },
};

/**
 * Notch entrance after the first-load logo lands (board "Logo 2 loader, then C"): the closed notch docks
 * into a small pill (380ms), shows each plugin's glyph for 400ms, then opens on music.
 */
const DOCK = 380;
const STEP = 400;
const INTRO: ReactNode[] = [
  <span key="timer" className="inline-flex" style={{ color: AMBER }}><Glyph size={13}>{glyphPaths.timer}</Glyph></span>,
  <span key="note" className="inline-flex" style={{ color: AMBER }}><Glyph size={13}>{glyphPaths.note}</Glyph></span>,
  <span key="globe" className="inline-flex" style={{ color: "#0A84FF" }}><Glyph size={13}>{glyphPaths.globe}</Glyph></span>,
  <span key="sonar" className="notch-sonar" />,
];

/** boot: closed notch under the first-load logo · intro: the entrance · cycle: plugins take turns. */
type Phase = "boot" | "intro" | "cycle";

const Cycle = createContext<{ index: number; phase: Phase; step: number; next: () => void; hold: (on: boolean) => void }>({ index: 0, phase: "cycle", step: 0, next: () => {}, hold: () => {} });

/**
 * The hero notch and the word wheel share one index: the wheel turns every 2.4s and the notch
 * swaps to that plugin. Hovering the notch holds both; a click or tap moves to the next plugin.
 * Starts after the first-load cover lifts, with the notch entrance when the logo loader ran (a click
 * skips it). Reduced motion: no entrance, no auto-turn, a tap still advances.
 */
export function HeroCycle({ children }: { children: ReactNode }) {
  const [index, setIndex] = useState(0);
  const [held, setHeld] = useState(false);
  const [ready, setReady] = useState(false);
  const [phase, setPhase] = useState<Phase>("cycle");
  const [step, setStep] = useState(0);
  const reduce = useReducedMotion();
  const phaseRef = useRef(phase);
  phaseRef.current = phase;
  const next = useCallback(() => {
    if (phaseRef.current !== "cycle") { setPhase("cycle"); return; }
    setIndex((value) => (value + 1) % STATES.length);
  }, []);

  // While the logo loader holds data-boot the notch stays closed (hidden under HeroBoot's copy until then).
  useLayoutEffect(() => {
    if (document.documentElement.hasAttribute("data-boot")) setPhase("boot");
  }, []);

  useEffect(() => {
    const root = document.documentElement;
    const start = () => { setReady(true); setPhase((value) => (value === "boot" ? (reduce ? "cycle" : "intro") : value)); };
    if (!root.hasAttribute("data-boot")) { start(); return; }
    const observer = new MutationObserver(() => { if (!root.hasAttribute("data-boot")) { start(); observer.disconnect(); } });
    observer.observe(root, { attributes: true, attributeFilter: ["data-boot"] });
    return () => observer.disconnect();
  }, [reduce]);

  useEffect(() => {
    if (phase !== "intro") return;
    const timer = window.setTimeout(() => (step < INTRO.length ? setStep(step + 1) : setPhase("cycle")), step === 0 ? DOCK : STEP);
    return () => window.clearTimeout(timer);
  }, [phase, step]);

  useEffect(() => {
    if (!ready || held || reduce || phase !== "cycle") return;
    const timer = window.setTimeout(next, HOLD);
    return () => window.clearTimeout(timer);
  }, [ready, held, reduce, phase, index, next]);

  return <Cycle.Provider value={{ index, phase, step, next, hold: setHeld }}>{children}</Cycle.Provider>;
}

const swap = {
  initial: { opacity: 0, filter: "blur(2px)", y: 3 },
  animate: { opacity: 1, filter: "blur(0px)", y: 0, transition: { duration: 0.2, delay: 0.06, ease: [0.22, 1, 0.36, 1] } },
  exit: { opacity: 0, filter: "blur(2px)", transition: { duration: 0.12 } },
} as const;

function Side({ id, children }: { id: string | number; children?: ReactNode }) {
  const reduce = useReducedMotion();
  return (
    <span className="relative flex items-center">
      <AnimatePresence mode="popLayout" initial={false}>
        <motion.span key={id} className="flex items-center" {...(reduce ? { initial: { opacity: 0 }, animate: { opacity: 1 }, exit: { opacity: 0 } } : swap)}>{children}</motion.span>
      </AnimatePresence>
    </span>
  );
}

export function HeroNotch() {
  const { index, phase, step, next, hold } = useContext(Cycle);
  const inner = useRef<HTMLSpanElement>(null);
  const [width, setWidth] = useState<number>();
  const plugin = STATES[index];
  // Boot: closed notch, empty. Intro: a small pill showing one glyph. Cycle: the plugin's own render.
  const state = phase === "boot" ? { ...plugin, style: "notch" as const, left: null, title: null, right: null }
    : phase === "intro" ? { ...plugin, style: "pill" as const, left: INTRO[step - 1] ?? null, title: null, right: null }
    : plugin;
  const key = phase === "cycle" ? index : `${phase}-${step}`;
  const shape = SHAPE[state.style];
  const pad = useRef(shape.pad);
  pad.current = shape.pad;

  // The shape eases to its content's width (300ms swap ease) instead of scaling the text.
  useLayoutEffect(() => {
    const node = inner.current;
    if (!node) return;
    const measure = () => setWidth(node.offsetWidth + pad.current * 2);
    measure();
    const observer = new ResizeObserver(measure);
    observer.observe(node);
    return () => observer.disconnect();
  }, [key]);

  return (
    <div className="relative inline-flex">
      <span aria-hidden="true" className="boot-closed" />
      <span aria-hidden="true" className="hero-ear hero-ear-l" style={{ opacity: state.style === "notch" ? 1 : 0 }} />
      <span aria-hidden="true" className="hero-ear hero-ear-r" style={{ opacity: state.style === "notch" ? 1 : 0 }} />
      <button
        type="button"
        data-hero-notch
        onClick={next}
        onPointerEnter={(event) => { if (event.pointerType === "mouse") hold(true); }}
        onPointerLeave={() => hold(false)}
        onFocus={() => hold(true)}
        onBlur={() => hold(false)}
        aria-label={`Notch preview: ${state.name}, ${state.style} style. Show the next plugin`}
        className="hero-notch flex cursor-pointer items-center justify-center overflow-hidden bg-black text-[#EDEDEF] focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-white"
        style={{ width, minWidth: shape.height, marginTop: shape.top, height: shape.height, borderRadius: shape.radius, boxShadow: shape.shadow }}
      >
        <span ref={inner} className="flex w-max shrink-0 items-center whitespace-nowrap" style={{ gap: shape.gap }}>
          <Side id={key}>{state.left}</Side>
          {state.style === "notch" ? <span className="w-[166px]" /> : state.title && <Side id={key}>{state.title}</Side>}
          {state.right && <Side id={key}>{state.right}</Side>}
        </span>
      </button>
    </div>
  );
}

/** Every word sits at its distance from the current one: sharp accent, then softer and blurrier below. */
export function HeroWheel() {
  const { index } = useContext(Cycle);
  const last = useRef(index);
  const previous = last.current;
  useEffect(() => { last.current = index; }, [index]);
  const n = STATES.length;
  const offset = (word: number, at: number) => { const d = (word - at + n) % n; return d > n / 2 ? d - n : d; };

  return (
    <span className="word-wheel">
      <span className="sr-only">music, focus, AI agents, notes, and your own plugin.</span>
      {STATES.map((item, word) => {
        const d = offset(word, index);
        return (
          <span key={item.word} aria-hidden="true" className="word-wheel-word" data-d={Math.max(-1, Math.min(3, d))} data-jump={Math.abs(d - offset(word, previous)) > 1 || undefined} style={{ transform: `translateY(${d * 1.15}em)` }}>
            {item.word}
          </span>
        );
      })}
    </span>
  );
}
