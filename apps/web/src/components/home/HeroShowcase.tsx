"use client";

import { createContext, useCallback, useContext, useEffect, useLayoutEffect, useRef, useState, type ReactNode } from "react";
import { AnimatePresence, motion, useReducedMotion } from "motion/react";
import { Glyph, glyphPaths } from "@/components/plugins/PluginGlyphs";

const AMBER = "#FF9F0A";
const HOLD = 2400;
const mono = "font-mono-tabular text-[11.5px] font-semibold";

/** Each wheel word and the collapsed notch its plugin draws (strings from the plugin renders). */
const STATES: Array<{ word: string; name: string; left: ReactNode; right?: ReactNode }> = [
  {
    word: "music.",
    name: "Music Stash",
    left: <span className="flex items-center gap-2 text-[12px] font-semibold"><span className="notch-bars"><i /><i /><i /></span>Weightless</span>,
    right: <span className={`${mono} flex items-center gap-[6px]`}><span className="box-border size-[10px] rounded-[5px] border-2 border-transparent border-r-[var(--accent)] border-t-[var(--accent)] shadow-[inset_0_0_0_2px_rgba(255,255,255,.15)]" />18:42</span>,
  },
  {
    word: "focus.",
    name: "Focus Timer",
    left: <span className="inline-flex" style={{ color: AMBER }}><Glyph size={14}>{glyphPaths.timer}</Glyph></span>,
    right: <span className={mono} style={{ color: AMBER }}>24:59</span>,
  },
  {
    word: "AI agents.",
    name: "AI Agent Monitor",
    left: <span className="inline-flex h-[20px] items-center gap-[5px] rounded-[10px] bg-[rgba(255,159,10,.16)] px-[8px] text-[11px] font-semibold text-[#FF9F0A]"><span className="size-[5px] rounded-[3px] bg-[#FF9F0A]" />Claude Code</span>,
    right: <span className="inline-flex text-[var(--muted)]"><Glyph size={13}>{glyphPaths.wave}</Glyph></span>,
  },
  {
    word: "notes.",
    name: "Quick Notes",
    left: <span className="inline-flex" style={{ color: AMBER }}><Glyph size={12}>{glyphPaths.note}</Glyph></span>,
    right: <span className={`${mono} text-[var(--muted)]`}>6 notes</span>,
  },
  {
    word: "your own plugin.",
    name: "your own plugin",
    left: <span className="flex items-center gap-2 text-[12px] font-semibold"><span className="size-[6px] rounded-full bg-[var(--accent)]" />My plugin</span>,
  },
];

const Cycle = createContext<{ index: number; next: () => void; hold: (on: boolean) => void }>({ index: 0, next: () => {}, hold: () => {} });

/**
 * The hero notch and the word wheel share one index: the wheel turns every 2.4s and the notch
 * swaps to that plugin. Hovering the notch holds both; a click or tap moves to the next plugin.
 * Starts after the first-load cover lifts. Reduced motion: no auto-turn, a tap still advances.
 */
export function HeroCycle({ children }: { children: ReactNode }) {
  const [index, setIndex] = useState(0);
  const [held, setHeld] = useState(false);
  const [ready, setReady] = useState(false);
  const reduce = useReducedMotion();
  const next = useCallback(() => setIndex((value) => (value + 1) % STATES.length), []);

  useEffect(() => {
    const root = document.documentElement;
    if (!root.hasAttribute("data-boot")) { setReady(true); return; }
    const observer = new MutationObserver(() => { if (!root.hasAttribute("data-boot")) { setReady(true); observer.disconnect(); } });
    observer.observe(root, { attributes: true, attributeFilter: ["data-boot"] });
    return () => observer.disconnect();
  }, []);

  useEffect(() => {
    if (!ready || held || reduce) return;
    const timer = window.setTimeout(next, HOLD);
    return () => window.clearTimeout(timer);
  }, [ready, held, reduce, index, next]);

  return <Cycle.Provider value={{ index, next, hold: setHeld }}>{children}</Cycle.Provider>;
}

const swap = {
  initial: { opacity: 0, filter: "blur(2px)", y: 3 },
  animate: { opacity: 1, filter: "blur(0px)", y: 0, transition: { duration: 0.2, delay: 0.06, ease: [0.22, 1, 0.36, 1] } },
  exit: { opacity: 0, filter: "blur(2px)", transition: { duration: 0.12 } },
} as const;

function Side({ id, children }: { id: number; children?: ReactNode }) {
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
  const { index, next, hold } = useContext(Cycle);
  const inner = useRef<HTMLSpanElement>(null);
  const [width, setWidth] = useState<number>();
  const state = STATES[index];

  // The pill eases to its content's width (300ms swap ease) instead of scaling the text.
  useLayoutEffect(() => {
    const node = inner.current;
    if (!node) return;
    const observer = new ResizeObserver(() => setWidth(node.offsetWidth + 28));
    observer.observe(node);
    return () => observer.disconnect();
  }, []);

  return (
    <div data-hero-notch className="inline-flex md:scale-[1.15]">
      <button
        type="button"
        onClick={next}
        onPointerEnter={(event) => { if (event.pointerType === "mouse") hold(true); }}
        onPointerLeave={() => hold(false)}
        onFocus={() => hold(true)}
        onBlur={() => hold(false)}
        aria-label={`Notch preview: ${state.name}. Show the next plugin`}
        className="hero-notch flex h-[34px] cursor-pointer items-center justify-center overflow-hidden rounded-[17px] bg-black text-[#EDEDEF] shadow-[0_18px_50px_rgba(0,0,0,.35)] focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-white"
        style={{ width }}
      >
        <span ref={inner} className="flex w-max shrink-0 items-center gap-[84px] whitespace-nowrap">
          <Side id={index}>{state.left}</Side>
          <Side id={index}>{state.right}</Side>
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
